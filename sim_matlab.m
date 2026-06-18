function sim_matlab(cfg)
% SIM_MATLAB  MATLAB 独立仿真主流程（J2 解析传播，V3.2）
%
% 以 SimConfig 对象为唯一输入，依次完成：
%   [1/5] 编队轨道传播（J2 解析）
%   [2/5] 三星编队对 P1 点的侦察可见性分析
%   [3/5] 编队对地面覆盖面积计算
%   [4/5] 六个典型地面点与区域/全球网格点覆盖统计
%   [5/5] TDOA 定位 CEP50 估算
%
% 输入：
%   cfg (1,1) SimConfig — 仿真配置对象（由 config.m 实例化）

arguments
    cfg (1,1) SimConfig
end
gp = GroundPoints();


% 路径初始化
sim_dir = fileparts(mfilename('fullpath'));
addpath(sim_dir);
addpath(fullfile(sim_dir, 'common'));
addpath(fullfile(sim_dir, 'coverage'));
addpath(fullfile(sim_dir, 'localization'));
addpath(fullfile(sim_dir, 'configs'));

%% ---- 批量对比模式 ----
%% ---- 单规模仿真主流程 ----
c   = cfg.constellation;
cv  = cfg.coverage;
ts  = cfg.timespan;
out = cfg.output;

if ~exist(out.output_dir, 'dir'), mkdir(out.output_dir); end

fprintf('================================================\n');
fprintf(' 三星编队星座覆盖仿真（%d簇 %d颗）\n', c.N_clusters, c.N_sat);
fprintf('================================================\n\n');

% 物理常数（persistent 单例，无需全局变量）
consts = Constants();

% 地面点
gp     = GroundPoints();

% 时间参数
t0 = juliandate(datetime(char(ts.t_start), 'InputFormat', 'dd MMM yyyy HH:mm:ss.SSS', 'Locale', 'en_US'));
t1 = juliandate(datetime(char(ts.t_stop),  'InputFormat', 'dd MMM yyyy HH:mm:ss.SSS', 'Locale', 'en_US'));
dt = ts.time_step / 86400;

% 分析区域中心 ECEF（用于可见性分析）
T_ecef = lla2ecef_custom(cv.center_lat, cv.center_lon, 0);

% 构造传递给上级 common/ 函数的轨道参数 struct
orb_params.R_E            = consts.R_E;
orb_params.mu             = consts.MU;
orb_params.J2             = consts.J2;
orb_params.omega_E        = consts.OMEGA_E;
orb_params.orbit_height   = c.orbit_height;
orb_params.inclination    = c.inclination;
orb_params.N_clusters     = c.N_clusters;
orb_params.N_planes       = c.N_clusters;
orb_params.clusters_per_plane = 1;
orb_params.RAAN_spacing   = c.RAAN_spacing;
orb_params.baseline_along = c.baseline_along;
orb_params.baseline_cross = c.baseline_cross;
orb_params.B_eff_km       = c.B_eff_km;
orb_params.t0             = t0;
orb_params.t1             = t1;
orb_params.dt             = dt;
orb_params.elev_min       = cv.elev_min;
orb_params.lat_T          = cv.center_lat;
orb_params.lon_T          = cv.center_lon;
orb_params.T_ecef         = T_ecef;
orb_params.ground_points  = gp.coords;
orb_params.gp_ids         = gp.ids;
orb_params.gp_names       = gp.names;

% 时间向量
t_vec = t0 : dt : t1;
N_t   = numel(t_vec);
t_hr  = (0 : N_t-1) * dt * 24;

%% [1/5] 轨道传播
fprintf('[1/5] 轨道传播（%d颗，%d时刻，步长%gs）...\n', ...
        c.N_sat, N_t, ts.time_step);
sats = gen_formation_const(orb_params);
[sat_pos, sat_vel] = propagate_j2(sats, t_vec);

%% [2/5] 编队可见性（覆盖分析和定位仿真共用）
fprintf('[2/5] 编队可见性分析...\n');
[cl_vis, ~, ~] = cluster_visibility(sat_pos, sats, T_ecef, cfg.coverage.elev_min);

% P1 点侦察可见概率（link_analysis 开启时输出详情）
if cfg.features.link_analysis
    p3_P1 = mean(any(cl_vis, 1)) * 100;
    fprintf('  P1 点编队侦察可见概率：%.1f%%\n', p3_P1);
else
    p3_P1 = 0;
end

%% [3/5]-[4/5] 覆盖分析（coverage_analysis）
if cfg.features.coverage_analysis

%% [3/5] 覆盖面积
fprintf('[3/5] 可监视区域面积计算...\n');
[area_inst, area_mean] = calc_monitored_area(sat_pos, sats, cfg, t_vec);
fprintf('  时均瞬时覆盖面积（%d簇并集）：%.2e km²\n', cfg.constellation.N_clusters, area_mean);

%% [4/5] 地面点 + 区域网格点覆盖
fprintf('[4/5] 六个典型地面点覆盖统计...\n');
gp_stats = calc_groundpoint_stats(sat_pos, sats, cfg, t_vec);

%% [4c/5] 第 1 簇三星覆盖详情（取 P1 点第一个三星共视窗口中点时刻）
g1 = gp_stats(1);
if ~isempty(g1.windows)
    win_mid_s    = (g1.windows(1,1) + g1.windows(1,2)) / 2;
    t_idx_detail = max(1, round(win_mid_s / (dt * 86400)) + 1);
else
    t_idx_detail = max(1, round(N_t / 2));
end
fprintf('[4c/5] 第 1 簇三星覆盖详情（过境窗口中点时刻）...\n');
print_point_coverage_detail(sat_pos, sats, cfg, t_vec, t_idx_detail, 1);

if cfg.coverage.global_coverage
    fprintf('[4b/5] 全球网格覆盖（纬度步长 %.0f°，等面积采样）...\n', ...
            cv.global_lat_step);
    grid_stats = calc_global_coverage(sat_pos, sats, cfg);
else
    fprintf('[4b/5] 区域网格覆盖（%.1f° 分辨率，%.0f° 半径）...\n', ...
            cv.grid_step, cv.radius);
    grid_stats = calc_grid_coverage(sat_pos, sats, cfg, t_vec);
end
end  % coverage_analysis

%% [5/5] 定位仿真（localization）
if cfg.features.localization
fprintf('[5/5] TDOA 定位精度估算...\n');
cep_stats = calc_formation_cep(sat_pos, sat_vel, sats, cl_vis, cfg, t_vec);
else
    cep_stats = struct('cep50_m',NaN,'cep_dop',NaN,'median_m',NaN,'frac_200m',0,'frac_500m',0);
    fprintf('[5/5] 定位仿真已跳过（features.localization=false）\n');
end  % localization

print_summary(c.N_clusters, cfg, p3_P1, area_mean, gp_stats, cep_stats);

plot_all(t_hr, cl_vis, area_inst, gp_stats, cep_stats, cfg, out.output_dir, grid_stats);
export_csv(gp_stats, cep_stats, area_mean, cfg, out.output_dir, grid_stats);

end
