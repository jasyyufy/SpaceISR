function cfg = config()
% CONFIG  三星编队星座仿真配置文件
%
% 直接修改本文件中的参数，然后在命令窗口运行：
%   main
%
% 所有参数均有默认值，未修改的字段自动使用默认值。
% 子类参数说明详见 common/ 目录下各 *Config.m 文件。
%
% 常用场景示例：
%   单簇区域分析（MATLAB）：N_clusters=1, global_coverage=false, mode='matlab'
%   四簇全球分析（MATLAB）：N_clusters=4, global_coverage=true,  mode='matlab'
%   四簇全球分析（STK）   ：N_clusters=4, global_coverage=true,  mode='stk'
% =========================================================================

addpath(fullfile(fileparts(mfilename('fullpath')), 'configs'));

cfg = SimConfig();

% =========================================================================
%  一、仿真模式
%  'matlab' — 纯 MATLAB 模式（J2 解析传播，快速估算，跨平台）
%  'stk'    — STK 联合仿真模式（精确数值传播，需要 STK 12.6 + Windows）
% =========================================================================
cfg.mode = 'matlab';


% =========================================================================
%  二、星座构型参数   →  详见 common/ConstellationConfig.m
% =========================================================================

% 编队簇数（每簇 3 颗星，总星数 = N_clusters × 3）
% 可选值：1 / 2 / 4 / 8
cfg.constellation.N_clusters = 4;

% 轨道高度（km）
cfg.constellation.orbit_height = 550;

% 轨道倾角（度），55° 可较好覆盖中低纬度目标区
cfg.constellation.inclination = 55;

% 相邻簇 RAAN 间隔（度），建议保持 360 / N_clusters
%   1 簇 → 360°，2 簇 → 180°，4 簇 → 90°，8 簇 → 45°
cfg.constellation.RAAN_spacing = 90;

% 编队沿迹基线（km）：沿轨道飞行方向的星间距，TDOA 主要基线
cfg.constellation.baseline_along = 150;

% 编队法向基线（km）：垂直轨道面方向的星间距，辅助 TDOA 测量
cfg.constellation.baseline_cross = 80;

% 只读（自动计算，勿修改）：
%   cfg.constellation.B_eff_km  ← sqrt((L_T/2)^2 + L_N^2)
%   cfg.constellation.N_sat     ← N_clusters × 3


% =========================================================================
%  三、覆盖区域参数   →  详见 common/CoverageConfig.m
% =========================================================================

% 卫星最低仰角约束（度），低于此仰角视为不可见
cfg.coverage.elev_min = 5;

% 分析模式：false = 区域分析（默认），true = 全球分析
cfg.coverage.global_coverage = false;

% ── 区域分析参数（global_coverage = false 时使用）──────────────────────

% 分析区域中心纬度（度，北纬为正）
cfg.coverage.center_lat = 35;

% 分析区域中心经度（度，东经为正）
cfg.coverage.center_lon = 115;

% 分析区域半径（度），1° ≈ 111 km
cfg.coverage.radius = 8;

% 区域分析网格分辨率（度）
%   2.0° →  ~61 格点，约  2 分钟（快速预览）
%   1.0° → ~229 格点，约  8 分钟（推荐）
%   0.5° → ~909 格点，约 30 分钟（精细，需同步将 time_step 缩短至 ≤5s）
cfg.coverage.grid_step = 1.0;

% ── 全球分析参数（global_coverage = true 时使用）───────────────────────

% 纬度分辨率（度）；经度步长由等面积条件 lon_res = lat_res/cos(lat) 自动推算
%   10° → ~404  格点，几分钟（快速预览，推荐）
%    5° → ~1632 格点，约 45 min（正式分析）
%    3° → ~4536 格点，约  2 h （精细，通常无必要）
% 注：600km 轨道覆盖半径约 19°，步长需小于覆盖半径才有意义（< 19°均可接受）
cfg.coverage.global_lat_step = 5;

% 纬度覆盖范围上限（度），格点纬度范围为 [-global_lat_limit, +global_lat_limit]
% 默认 85° 覆盖除极点外的全部区域（极点附近覆盖意义有限）
% 注意：此值必须设为 85（或接近值），不要与步长混淆
cfg.coverage.global_lat_limit = 85;


% =========================================================================
%  四、仿真时段参数   →  详见 common/TimespanConfig.m
% =========================================================================

% 仿真开始时刻（STK UTCG 格式：'DD Mon YYYY HH:MM:SS.mmm'）
% MATLAB 模式和 STK 模式均使用此字段
cfg.timespan.t_start = '21 Mar 2024 00:00:00.000';

% 仿真结束时刻（默认与 t_start 间隔 24 小时）
cfg.timespan.t_stop  = '22 Mar 2024 00:00:00.000';

% 时间步长（秒）— 仅 MATLAB 模式传播器使用
% 10 s 在 550 km 轨道下位置误差 < 0.1 km
cfg.timespan.time_step = 10;


% =========================================================================
%% ── 功能开关 ───────────────────────────────────────────────────────────
% 关闭不需要的模块可显著缩短运行时间
cfg.features.coverage_analysis = true;   % 覆盖分析（地面点过境/网格覆盖/覆盖图）
cfg.features.link_analysis     = false;  % 链路计算（侦察可见概率）
cfg.features.localization      = false;  % 定位仿真（TDOA CEP50）

%% ── 链路预算参数（features.link_analysis=true 时生效）──────────────────
cfg.link.frequency_ghz  = 0.3125;   % 目标信号载波频率（GHz）
cfg.link.eirp_dbw       = 19.0;     % 目标发射 EIRP（dBW）
cfg.link.gt_db_k        = -3.4;     % 侦察卫星接收品质因数 G/T（dB/K）
cfg.link.bandwidth_mhz  = 1.0;      % 侦察接收带宽（MHz）
cfg.link.atmos_loss     = true;     % 大气吸收损耗
cfg.link.rain_loss      = false;    % 雨衰（建议 3GHz 以上启用）
cfg.link.iono_loss      = true;     % 电离层衰落

%  五、输出控制参数   →  详见 common/OutputConfig.m
% =========================================================================

% 结果文件保存目录（不存在时自动创建）
cfg.output.output_dir = 'results';

% 批量对比模式（MATLAB 模式）：true = 依次运行 1/2/4/8 簇并生成对比图

% 批量对比模式（STK 模式）：true = 依次运行 1/2/4/8 簇并生成对比图


% =========================================================================
%  六、STK 专用参数   →  详见 common/StkConfig.m
%  （mode = 'matlab' 时此节全部忽略）
% =========================================================================

% STK 场景名称（仅允许 ASCII 字母、数字、下划线）
cfg.stk.scenario_name = 'Formation_Const';

% 仿真完成后是否关闭 STK 窗口
%   false — 保留窗口（调试时推荐，可在 STK 中直观查看结果）
%   true  — 自动关闭（批量无人值守运行时使用）
cfg.stk.cleanup = false;

end
