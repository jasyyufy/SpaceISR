function [scenario, sats, target_pts, cov_area] = stk_build_scenario(root, cfg)
% STK_BUILD_SCENARIO  在 STK 12 中构建三星编队星座场景（STK 12.6）
%
% COM API 使用规则（基于 STK 官方文档 + MATLAB 示例）：
%
%   IAgStkObjectCollection 方法：
%     Children.New('eAreaTarget', name)  — 字符串枚举，返回 IAgStkObject
%     Children.Item(name)                — 按名称查找（不是 GetObjectByName）
%     Children.Item(index)               — 按索引查找（0-based）
%
%   IAgAreaTarget 属性：
%     AreaType = 'eEllipse'              — 字符串枚举（不是整数0）
%     AreaTypeData                       — 返回 IAgAreaTypeEllipse
%       .SemiMajorAxis                   — 单位 km（距离维度，不是度）
%       .SemiMinorAxis                   — 单位 km
%       .Bearing                         — 方位角（度）
%     Position.AssignGeodetic(lat,lon,alt) — 设置圆心（alt单位：m）
%
%   AgESTKObjectType（MATLAB中用字符串）：
%     'eTarget'     — 地面目标点（支持 GetAccessToObject，ePlace 不支持）
%     'eAreaTarget' — 区域目标（确认可用）
%     'eSatellite'  — 卫星（确认可用）
%
% 输入：
%   root (1,1)          — AgStkObjectRoot COM 对象
%   cfg  (1,1) SimConfig — 仿真配置对象
% 输出：
%   scenario   — STK Scenario COM 对象
%   sats       — (1×N_sat) cell，STK Satellite COM 对象
%   target_pts — (1×6)    cell，STK Place COM 对象
%   cov_area   — STK AreaTarget COM 对象

arguments
    root (1,1)
    cfg  (1,1) SimConfig
end

consts = Constants();

consts.R_E = 6378.137;   % km

%% ── 创建或重置场景 ──────────────────────────────────────────────
fprintf('  初始化STK场景：%s\n', cfg.stk.scenario_name);
try
    root.CloseScenario();
catch
end
root.NewScenario(cfg.stk.scenario_name);
scenario = root.CurrentScenario;
scenario.SetTimePeriod(char(cfg.timespan.t_start), char(cfg.timespan.t_stop));
scenario.Epoch = char(cfg.timespan.t_start);
root.ExecuteCommand('Animate * Reset');

%% ── 建立六个典型目标点 ─────────────────────────────────────────
% 对象名称纯 ASCII，避免 STK 地图标签乱码
gp_lats = [35,  15,  50,  40,  25,  10];
gp_lons = [115, 115, 130,  65, 140,  75];
gp_nms  = {'P1_35N115E','P2_15N115E','P3_50N130E', ...
           'P4_40N065E','P5_25N140E','P6_10N075E'};
gp_desc = {'P1 中国中部','P2 南海','P3 东北亚', ...
           'P4 中亚','P5 西太平洋','P6 印度洋'};

target_pts = cell(1, 6);
for gi = 1:6
    % eTarget 支持 GetAccessToObject（ePlace 不支持 Access 计算）
    pt = scenario.Children.New('eTarget', gp_nms{gi});
    pt.Position.AssignGeodetic(gp_lats(gi), gp_lons(gi), 0);
    try
        pt.Description = gp_desc{gi};
    catch
    end
    % 在目标点上设置最低仰角约束，与 MATLAB 仿真保持一致
    % 约束来自 cfg.coverage.elev_min，对所有 Access 计算统一生效
    try
        ec = pt.AccessConstraints.AddConstraint('eCstrElevationAngle');
        ec.EnableMin = true;
        ec.Min       = cfg.coverage.elev_min;
    catch
    end
    target_pts{gi} = pt;
    fprintf('  目标点%d：%s %s (%.0f°N,%.0f°E)  仰角门限≥%.0f°\n', ...
            gi, gp_desc{gi}, gp_nms{gi}, gp_lats(gi), gp_lons(gi), cfg.coverage.elev_min);
end

%% ── 建立圆形覆盖区域 ────────────────────────────────────────────
% 官方 MATLAB 示例（来自 STK DevKit Help IAgAreaTarget）：
%   areaTarget = root.CurrentScenario.Children.New('eAreaTarget','MyAreaTarget')
%   root.BeginUpdate()
%   areaTarget.AreaType = 'eEllipse'
%   ellipse = areaTarget.AreaTypeData
%   ellipse.SemiMajorAxis = 85.25   % km
%   ellipse.SemiMinorAxis = 80.75   % km
%   ellipse.Bearing = 44            % deg
%   root.EndUpdate()

area_name = sprintf('CovArea_R%02ddeg_%dN%dE', ...
                    round(cfg.coverage.radius), round(cfg.coverage.center_lat), round(cfg.coverage.center_lon));

% 用字符串枚举 'eAreaTarget'（官方确认的 MATLAB 用法）
cov_area = scenario.Children.New('eAreaTarget', area_name);

root.BeginUpdate();
% 设置为椭圆类型（字符串枚举）
cov_area.AreaType = 'eEllipse';
ellipse = cov_area.AreaTypeData;
% SemiMajorAxis/SemiMinorAxis 单位是 km（距离维度）
% cfg.coverage.radius 单位是度，换算：1° ≈ 111 km
radius_km = cfg.coverage.radius * 111.0;
ellipse.SemiMajorAxis = radius_km;
ellipse.SemiMinorAxis = radius_km;
ellipse.Bearing       = 0;         % 方位角（度），圆形时为 0
root.EndUpdate();

% 设置圆心位置
cov_area.Position.AssignGeodetic(cfg.coverage.center_lat, cfg.coverage.center_lon, 0);

fprintf('  覆盖区域：%s，半径%.1f°（%.0fkm），中心(%.1f°N,%.1f°E)\n', ...
        area_name, cfg.coverage.radius, radius_km, cfg.coverage.center_lat, cfg.coverage.center_lon);

%% ── 生成编队轨道参数 ─────────────────────────────────────────
% 直接用 cfg 构造传给 gen_formation_const 的轨道参数 struct
consts = Constants();
orb_p.R_E            = consts.R_E;
orb_p.mu             = consts.MU;
orb_p.J2             = consts.J2;
orb_p.omega_E        = consts.OMEGA_E;
orb_p.orbit_height   = cfg.constellation.orbit_height;
orb_p.inclination    = cfg.constellation.inclination;
orb_p.N_clusters     = cfg.constellation.N_clusters;
orb_p.N_planes       = cfg.constellation.N_clusters;
orb_p.clusters_per_plane = 1;
orb_p.RAAN_spacing   = cfg.constellation.RAAN_spacing;
orb_p.baseline_along = cfg.constellation.baseline_along;
orb_p.baseline_cross = cfg.constellation.baseline_cross;
orb_p.t0 = juliandate(datetime(char(cfg.timespan.t_start), 'InputFormat','dd MMM yyyy HH:mm:ss.SSS','Locale','en_US'));
orb = gen_formation_const(orb_p);

%% ── 批量创建卫星 ────────────────────────────────────────────────
a_km      = consts.R_E + cfg.constellation.orbit_height;
cl_colors = {'cyan','yellow','magenta','green','red','blue','white','orange'};
N_sat     = numel(orb);
sats      = cell(1, N_sat);

for si = 1:N_sat
    o   = orb(si);
    cl  = o.cluster_id;
    col = cl_colors{mod(cl-1, numel(cl_colors))+1};
    nm  = sprintf('C%02d_%s', cl, role_to_ascii(o.role));

    sats{si} = create_sat(scenario, root, nm, a_km, o.e, ...
                          rad2deg(o.i),    rad2deg(o.RAAN), ...
                          rad2deg(o.w),    rad2deg(o.M0), ...
                          char(cfg.timespan.t_start),     col);

    % 为每颗卫星添加天线 Sensor（圆锥波束或喇叭天线）
    try
        sensor = sats{si}.Children.New('eSensor', 'Antenna');
        sensor.CommonTasks.SetPatternSimpleCone( ...
            cfg.constellation.antenna.half_angle);   % 半波束角（度）
        if cfg.constellation.antenna.beam_type == "horn"
            % 喇叭天线：在 STK 中用 Gaussian 增益模式
            try
                sensor.Pattern.Type = 'eGaussian';
                sensor.Pattern.BeamwidthHalfAngle = ...
                    cfg.constellation.antenna.half_angle;
            catch
                % 部分版本不支持 Gaussian，回退到 SimpleCone
            end
        end
    catch
        % STK 版本差异导致 Sensor 创建失败时跳过
    end

    fprintf('  卫星 %d/%d：%s（簇%d，%s）\n', si, N_sat, nm, cl, o.role);
end

fprintf('  场景构建完成：%d颗卫星，6个目标点，覆盖区域已建立\n', N_sat);
fprintf('  天线配置：%s，半波束角 %.0f°\n', ...
        cfg.constellation.antenna.beam_type, cfg.constellation.antenna.half_angle);
end
