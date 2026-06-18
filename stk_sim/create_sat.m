function sat = create_sat(scenario, root, name, a_km, e, inclination, RAAN_deg, w_deg, M0_deg, epoch_utcg, color)
% CREATE_SAT  在 STK 12 场景中创建 J2 摄动传播卫星（STK 12.6）
%
% 基于 STK 官方 IAgVePropagatorJ2Perturbation MATLAB 示例：
%   1. scenario.Children.New('eSatellite', name) 创建卫星对象
%   2. sat.SetPropagatorType('ePropagatorJ2Perturbation') 设置传播器
%   3. 通过 sat.Propagator.InitialState.Representation 设置开普勒根数
%   4. prop.Propagate() 执行传播
%
% IAgOrbitStateClassical 接口（STK COM）：
%   SizeShapeType    = 'eSizeShapeSemimajorAxis'
%   SizeShape.SemiMajorAxis = a_km                        (单位：km)
%   SizeShape.Eccentricity  = e
%   Orientation.Inclination = inclination                     (度)
%   Orientation.ArgOfPerigee = w_deg                      (度)
%   Orientation.AscNodeType = 'eAscNodeRAAN'
%   Orientation.AscNode.Value = RAAN_deg                  (度)
%   LocationType = 'eLocationMeanAnomaly'
%   Location.Value = M0_deg                               (度)
%
% 输入：
%   scenario    — STK Scenario COM 对象
%   root        — AgStkObjectRoot COM 对象
%   name        — (1×1) string，卫星名称（纯 ASCII）
%   a_km        — (1×1) double，半长轴（km），> 6378
%   e           — (1×1) double，离心率，[0, 1)
%   inclination     — (1×1) double，倾角（度），[0, 180]
%   RAAN_deg    — (1×1) double，升交点赤经（度）
%   w_deg       — (1×1) double，近地点辐角（度）
%   M0_deg      — (1×1) double，初始平近点角（度）
%   epoch_utcg  — (1×1) string，历元 UTCG 字符串
%   color       — (1×1) string，轨迹颜色名，默认 'cyan'
% 输出：
%   sat — STK Satellite COM 对象

arguments
    scenario    (1,1)
    root        (1,1)
    name        (1,1) string
    a_km        (1,1) double {mustBeGreaterThan(a_km, 6378)}
    e           (1,1) double {mustBeInRange(e, 0, 1, "exclusive")}
    inclination     (1,1) double {mustBeInRange(inclination, 0, 180)}
    RAAN_deg    (1,1) double
    w_deg       (1,1) double
    M0_deg      (1,1) double
    epoch_utcg  (1,1) string
    color       (1,1) string = "cyan"
end

nm = char(name);

%% 1. 创建卫星对象（字符串枚举 'eSatellite'）
sat = scenario.Children.New('eSatellite', nm);

%% 2. 设置传播器类型为 J2 Perturbation
sat.SetPropagatorType('ePropagatorJ2Perturbation');

%% 3. 配置传播器参数
prop = sat.Propagator;

% 设置历元（同时也用作 EphemerisInterval 的起点参考）
prop.InitialState.Representation.Epoch = char(epoch_utcg);

% 获取经典开普勒根数表示，并配置各分量
% ConvertTo 返回 IAgOrbitStateClassical 接口
keplerian = prop.InitialState.Representation.ConvertTo('eOrbitStateClassical');

% 大小/形状：用半长轴+离心率
keplerian.SizeShapeType = 'eSizeShapeSemimajorAxis';
keplerian.SizeShape.SemiMajorAxis = a_km;
keplerian.SizeShape.Eccentricity  = e;

% 方位：倾角 + 近地点辐角 + RAAN
keplerian.Orientation.Inclination  = inclination;
keplerian.Orientation.ArgOfPerigee = w_deg;
keplerian.Orientation.AscNodeType  = 'eAscNodeRAAN';
keplerian.Orientation.AscNode.Value = RAAN_deg;

% 位置：用平近点角
keplerian.LocationType   = 'eLocationMeanAnomaly';
keplerian.Location.Value = M0_deg;

% 将经典根数赋回 Representation
prop.InitialState.Representation.Assign(keplerian);

%% 4. 执行传播
prop.Propagate();

%% 5. 设置轨迹颜色（VO 命令，失败不中断）
try
    root.ExecuteCommand(sprintf('VO */Satellite/%s Pass3D Color %s', nm, char(color)));
catch
end
end
