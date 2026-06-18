function detail = print_point_coverage_detail(sat_pos, sats, cfg, t_vec, t_idx, cl_id)
% PRINT_POINT_COVERAGE_DETAIL  输出指定时刻、指定簇的三星覆盖详细信息
%
% 计算内容（与地面点无关，仅依赖三星轨道位置）：
%   · 当前时刻（UTC 字符串）
%   · 三颗星各自的星下点坐标
%   · 三颗星两两之间的基线距离
%   · 单星覆盖球冠面积（精确公式）
%   · 一簇三星覆盖并集面积（任意一星覆盖即可）
%   · 一簇三星覆盖交集面积（三星同时覆盖的公共区域）
%   · 交集/并集/单星 的面积比值
%
% 用法（在 sim_matlab 内部或命令行调用）：
%   detail = print_point_coverage_detail(sat_pos, sats, params, t_vec, t_idx);
%   detail = print_point_coverage_detail(sat_pos, sats, params, t_vec, t_idx, 2);
%
% 输入：
%   sat_pos (N_sat,N_t,3) double — 各卫星 ECEF 坐标（km）
%   sats    (N_sat,1)     struct — 卫星参数（含 cluster_id, role）
%   params  (1,1)         struct — 仿真参数（含 R_E, orbit_height, elev_min, t0, dt）
%   t_vec   (1,N_t)       double — 时间向量（JD）
%   t_idx   (1,1)         double — 时刻索引（1-based），默认仿真中点
%   cl_id   (1,1)         double — 簇编号，默认第 1 簇

arguments (Input)
    sat_pos (:,:,:) double
    sats    (:,1)   struct
    cfg    (1,1)   SimConfig
    t_vec   (1,:)   double {mustBeNonempty}
    t_idx   (1,1)   double {mustBePositive} = 1
    cl_id   (1,1)   double {mustBePositive} = 1
end

% 载入物理常数（全局变量）


arguments (Output)
    detail (1,1) struct
end

consts = Constants();
R_E = consts.R_E;
t0 = juliandate(datetime(char(cfg.timespan.t_start), 'InputFormat','dd MMM yyyy HH:mm:ss.SSS','Locale','en_US'));
dt = cfg.timespan.time_step / 86400;

N_t   = size(sat_pos, 2);
t_idx = min(max(round(t_idx), 1), N_t);

%% ── 基本参数 ────────────────────────────────────────────────────────────
orbit_height  = cfg.constellation.orbit_height;
el_r   = deg2rad(cfg.coverage.elev_min);
rho    = acos(consts.R_E * cos(el_r) / (consts.R_E + orbit_height)) - el_r;   % 单星覆盖圆地心角（rad）
rho_km = consts.R_E * rho;                                        % 覆盖圆半径（km）
A1     = 2 * pi * consts.R_E^2 * (1 - cos(rho));                 % 单星覆盖面积（km²）

%% ── 当前时刻字符串 ──────────────────────────────────────────────────────
ep_s   = (t_vec(t_idx) - t0) * 86400;
t_abs  = datetime(t0, 'convertFrom', 'juliandate') + seconds(ep_s);
dt_str = char(datetime(t_abs, 'Format', 'yyyy-MM-dd HH:mm:ss'));

%% ── 提取指定簇的三颗星 ──────────────────────────────────────────────────
cl_ids_all = unique([sats.cluster_id]);
if ~ismember(cl_id, cl_ids_all)
    error('print_point_coverage_detail:badCluster', ...
          '簇编号 %d 不存在，可用编号：%s', cl_id, mat2str(cl_ids_all));
end
sat_idx = find([sats.cluster_id] == cl_id);   % 该簇的卫星全局索引
N_s     = numel(sat_idx);

%% ── 各星位置与星下点 ────────────────────────────────────────────────────
sat_info = struct();
sub_lats = zeros(N_s, 1);
sub_lons = zeros(N_s, 1);

for k = 1:N_s
    si  = sat_idx(k);
    pos = squeeze(sat_pos(si, t_idx, :));   % ECEF [3×1]

    % 星下点
    p_sub   = pos * consts.R_E / norm(pos);
    sub_lat = rad2deg(atan2(p_sub(3), sqrt(p_sub(1)^2 + p_sub(2)^2)));
    sub_lon = rad2deg(atan2(p_sub(2), p_sub(1)));

    sat_info(k).role    = sats(si).role;
    sat_info(k).pos     = pos';            % [1×3] km
    sat_info(k).sub_lat = sub_lat;
    sat_info(k).sub_lon = sub_lon;
    sat_info(k).alt_km  = norm(pos) - consts.R_E;

    sub_lats(k) = sub_lat;
    sub_lons(k) = sub_lon;
end

%% ── 两两基线距离 ────────────────────────────────────────────────────────
pairs = nchoosek(1:N_s, 2);
baseline_km = zeros(size(pairs, 1), 1);
for pair_i = 1:size(pairs, 1)
    i = pairs(pair_i,1);  j = pairs(pair_i,2);
    baseline_km(pair_i) = haversine_km(sub_lats(i), sub_lons(i), ...
                                    sub_lats(j), sub_lons(j), consts.R_E);
end

%% ── 覆盖面积（Monte Carlo）──────────────────────────────────────────────
% 采样区域：以第一颗星星下点为中心，(rho_deg+1°) 的矩形
rho_deg  = rad2deg(rho);
half_deg = rho_deg + 1.0;
center_lat    = sub_lats(1);  center_lon = sub_lons(1);
cos_lat  = max(cos(deg2rad(center_lat)), 0.1);
lat1 = center_lat - half_deg;   lat2 = center_lat + half_deg;
lon1 = center_lon - half_deg / cos_lat;
lon2 = center_lon + half_deg / cos_lat;

A_box = consts.R_E^2 * deg2rad(lon2-lon1) * ...
        (sin(deg2rad(lat2)) - sin(deg2rad(lat1)));

N_mc  = 50000;   % 50000点精度约0.5%，比500000快10×
rng(42);
lat_s = lat1 + (lat2-lat1) .* rand(N_mc, 1);
lon_s = lon1 + (lon2-lon1) .* rand(N_mc, 1);

in_any = false(N_mc, 1);
in_all = true(N_mc,  1);
for k = 1:N_s
    d    = haversine_km(lat_s, lon_s, sub_lats(k), sub_lons(k), consts.R_E);
    in_k = d <= rho_km;
    in_any = in_any | in_k;
    in_all = in_all & in_k;
end

A_union     = A_box * sum(in_any) / N_mc;
A_intersect = A_box * sum(in_all) / N_mc;

%% ── 打印输出 ────────────────────────────────────────────────────────────
W   = 68;
SEP = repmat('─', 1, W);
EQ  = repmat('═', 1, W);

fprintf('\n╔%s╗\n', EQ);
fprintf('║  一簇三星覆盖详情  簇 C%02d  时刻 %s%s║\n', ...
        cl_id, dt_str, repmat(' ', 1, W-14-numel(dt_str)));
fprintf('╠%s╣\n', EQ);

% 轨道参数
fprintf('║  轨道高度 %.0f km  覆盖圆半径 %.2f°（%.0f km）  仰角门限 %.0f°%s║\n', ...
        orbit_height, rho_deg, rho_km, cfg.coverage.elev_min, ...
        repmat(' ', 1, W-54));
fprintf('╟%s╢\n', SEP);

% 各星星下点
fprintf('║  %-18s  %-14s  %-14s  %-8s║\n', '卫星角色', '星下点纬度', '星下点经度', '轨道高度');
fprintf('╟%s╢\n', SEP);
for k = 1:N_s
    fprintf('║  %-18s  %+10.4f°N  %+10.4f°E  %7.1f km║\n', ...
            sat_info(k).role, sat_info(k).sub_lat, sat_info(k).sub_lon, ...
            sat_info(k).alt_km);
end
fprintf('╟%s╢\n', SEP);

% 两两基线
fprintf('║  星间基线距离（地面投影弧长）%s║\n', repmat(' ', 1, W-17));
for pair_i = 1:size(pairs,1)
    i = pairs(pair_i,1);  j = pairs(pair_i,2);
    fprintf('║    %s ↔ %s : %7.2f km  (覆盖半径的 %.2f%%)%s║\n', ...
            sat_info(i).role, sat_info(j).role, baseline_km(pair_i), ...
            baseline_km(pair_i)/rho_km*100, ...
            repmat(' ', 1, W - 22 - numel(sat_info(i).role) - numel(sat_info(j).role)));
end
fprintf('╠%s╣\n', EQ);

% 面积汇总
fprintf('║  覆盖面积（随机采样估算 N=%-5d，精度~0.5%%）%s║\n', N_mc, repmat(' ', 1, W-38));
fprintf('╟%s╢\n', SEP);
fprintf('║  单星覆盖球冠面积  A₁  = %11.4e km²   100.00%%%s║\n', ...
        A1, repmat(' ', 1, W-47));
fprintf('║  三星并集面积      A∪  = %11.4e km²  %6.2f%%%s║\n', ...
        A_union, A_union/A1*100, repmat(' ', 1, W-48));
fprintf('║  三星交集面积      A∩  = %11.4e km²  %6.2f%%%s║\n', ...
        A_intersect, A_intersect/A1*100, repmat(' ', 1, W-48));
fprintf('║  交集/并集比       A∩/A∪ = %.4f（越接近1说明三星重叠越高）%s║\n', ...
        A_intersect/A_union, repmat(' ', 1, W-51));
fprintf('╚%s╝\n\n', EQ);

%% ── 返回 struct ─────────────────────────────────────────────────────────
detail.datetime_str = dt_str;
detail.cluster_id   = cl_id;
detail.sat_info     = sat_info;
detail.rho_km       = rho_km;
detail.A_single     = A1;
detail.A_union      = A_union;
detail.A_intersect  = A_intersect;
detail.baseline_km  = baseline_km;
end


% ── 内部辅助函数 ─────────────────────────────────────────────────────────

function d = haversine_km(lat1, lon1, lat2_d, lon2_d, R)
% 批量计算球面距离（km），支持向量化

arguments (Input)
    lat1   (:,1) double
    lon1   (:,1) double
    lat2_d (1,1) double
    lon2_d (1,1) double
    R      (1,1) double {mustBePositive}
end

arguments (Output)
    d (:,1) double
end

a1  = deg2rad(lat1);  o1 = deg2rad(lon1);
a2  = deg2rad(lat2_d); o2 = deg2rad(lon2_d);
da  = a2 - a1;  do_ = o2 - o1;
s   = sin(da/2).^2 + cos(a1) .* cos(a2) .* sin(do_/2).^2;
d   = R * 2 .* asin(sqrt(min(s, 1)));
end
