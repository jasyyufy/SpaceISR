function grid_stats = calc_grid_coverage(sat_pos, sats, cfg, t_vec)
% CALC_GRID_COVERAGE  区域网格覆盖分析（纯 MATLAB 版）
%
% 对圆形分析区域内所有格点计算 leader 星覆盖时序，统计过境次数、
% 时长和重访间隔。格点由 gen_region_grid 生成，单点计算由
% calc_point_coverage 完成（与全球分析共用）。
%
% 与 STK 版 compute_grid_access.m 对应；两者存在约 5–15% 的系统性差异
%（J2 解析传播 vs STK 精确数值传播，属方法论差异，非 bug）。
%
% 输入：
%   sat_pos (N_sat,N_t,3) double  — 各卫星 ECEF 坐标（km），由传播器输出
%   sats    (N_sat,1)     struct  — 卫星参数 struct 数组（含 cluster_id, role）
%   params  (1,1)         struct  — 仿真参数 struct（含 lat_T, lon_T, grid_radius,
%                                   grid_step, elev_min, time_step, R_E）
%   t_vec   (1,N_t)       double  — 时间向量（JD）
%
% 输出：
%   grid_stats (1,N_pts) struct — 各格点覆盖统计，字段见 calc_point_coverage

arguments
    sat_pos (:,:,:) double
    sats    (:,1)   struct
    cfg    (1,1)   SimConfig
    t_vec   (1,:)   double {mustBeNonempty}
end
consts = Constants();
R_E = consts.R_E;
dt = cfg.timespan.time_step / 86400;


%% 参数
center_lat  = cfg.coverage.center_lat;
center_lon  = cfg.coverage.center_lon;
radius = cfg.coverage.radius;
res    = cfg.coverage.grid_step;
time_step   = dt * 86400;
elev_min = cfg.coverage.elev_min;

%% 生成格点（中心点排首位）
[gp_lats, gp_lons] = gen_region_grid(center_lat, center_lon, radius, res);
N_pts = numel(gp_lats);
fprintf('  区域网格覆盖计算：%d 个格点（%.1f° 分辨率，%.0f° 半径）...\n', ...
        N_pts, res, radius);

%% 提取各簇 leader 星位置
leader_pos = get_leader_pos(sat_pos, sats);

%% 逐格点计算（调用公用函数）
grid_stats = repmat(calc_point_coverage(center_lat, center_lon, 'INIT', ...
                    leader_pos, time_step, elev_min, R_E, cfg.constellation.antenna), 1, N_pts);

n_report = max(1, floor(N_pts / 10));
for pi = 1:N_pts
    nm = sprintf('GRID_%04d', pi);
    if pi == 1, nm = 'GP_CENTER'; end

    grid_stats(pi) = calc_point_coverage( ...
        gp_lats(pi), gp_lons(pi), nm, leader_pos, time_step, elev_min, R_E);

    if mod(pi, n_report) == 0 || pi == N_pts
        fprintf('    进度：%d/%d（%.0f%%）\n', pi, N_pts, pi/N_pts*100);
    end
end

g0 = grid_stats(1);
fprintf('  中心点：%d 次过境，均时长 %.1f min，均重访 %.1f min，最大重访 %.1f min\n', ...
        g0.n_passes, g0.mean_dur_min, g0.mean_gap_min, g0.max_gap_min);
end


%% ── 内部辅助 ────────────────────────────────────────────────────────────
function leader_pos = get_leader_pos(sat_pos, sats)
% 提取各簇 leader 星的位置序列 [N_cl × N_t × 3]
    cl_ids     = unique([sats.cluster_id]);
    N_cl       = numel(cl_ids);
    leader_idx = zeros(N_cl, 1);
    for ci = 1:N_cl
        idx   = find([sats.cluster_id] == cl_ids(ci));
        roles = {sats(idx).role};
        ldr   = idx(strcmp(roles, 'leader'));
        leader_idx(ci) = ldr(1);
    end
    leader_pos = sat_pos(leader_idx, :, :);
end
