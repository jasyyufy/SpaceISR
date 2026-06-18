function global_stats = calc_global_coverage(sat_pos, sats, cfg)
% CALC_GLOBAL_COVERAGE  全球网格覆盖分析（纯 MATLAB 版）
%
% 生成全球等面积格点网格，对每个格点计算 leader 星覆盖时序，
% 统计过境次数、时长和重访间隔，用于绘制全球覆盖地图。
%
% 格点生成策略（gen_global_grid）：
%   纬度按 global_lat_step 均匀划分；
%   每个纬度带的经度步长 = global_lat_step / cos(lat)，
%   使各格点代表的球面面积近似相等，避免高纬度过度采样。
%
% 单点覆盖计算由 calc_point_coverage 完成（与区域分析共用）。
%
% 输入：
%   sat_pos (N_sat,N_t,3) double — 各卫星 ECEF 坐标（km）
%   sats    (N_sat,1)     struct — 卫星参数 struct 数组（含 cluster_id, role）
%   params  (1,1)         struct — 仿真参数 struct（含 global_lat_step,
%                                  global_lat_limit, elev_min, time_step, R_E）
%
% 输出：
%   global_stats (1,N_pts) struct — 各格点覆盖统计，字段见 calc_point_coverage
%
% 完成后额外打印全球统计摘要（均值重访、覆盖率等）

arguments
    sat_pos (:,:,:) double
    sats    (:,1)   struct
    cfg    (1,1)   SimConfig
end
consts = Constants();
R_E = consts.R_E;
dt = cfg.timespan.time_step / 86400;


%% 参数
lat_res = cfg.coverage.global_lat_step;
lat_max = cfg.coverage.global_lat_limit;
time_step    = dt * 86400;
elev_min  = cfg.coverage.elev_min;

%% 生成全球等面积格点
[gp_lats, gp_lons] = gen_global_grid(lat_res, lat_max);
N_pts = numel(gp_lats);
fprintf('  全球网格覆盖计算：%d 个格点（纬度步长 %.0f°，等面积经度步长）...\n', ...
        N_pts, lat_res);

%% 提取各簇 leader 星位置
cl_ids     = unique([sats.cluster_id]);
N_cl       = numel(cl_ids);
leader_idx = zeros(N_cl, 1);
for ci = 1:N_cl
    idx   = find([sats.cluster_id] == cl_ids(ci));
    roles = {sats(idx).role};
    ldr   = idx(strcmp(roles, 'leader'));
    leader_idx(ci) = ldr(1);
end
leader_pos = sat_pos(leader_idx, :, :);   % [N_cl × N_t × 3]

%% 逐格点计算（调用公用函数）
global_stats = repmat( ...
    calc_point_coverage(0, 0, 'INIT', leader_pos, time_step, elev_min, R_E, cfg.constellation.antenna), ...
    1, N_pts);

n_report = max(1, floor(N_pts / 20));   % 每 5% 报告一次
t_start  = tic;

for pi = 1:N_pts
    nm = sprintf('GL_%05d_%.0fN_%.0fE', pi, gp_lats(pi), gp_lons(pi));

    global_stats(pi) = calc_point_coverage( ...
        gp_lats(pi), gp_lons(pi), nm, leader_pos, time_step, elev_min, R_E);

    if mod(pi, n_report) == 0 || pi == N_pts
        elapsed  = toc(t_start);
        eta_s    = elapsed / pi * (N_pts - pi);
        fprintf('    进度：%d/%d（%.0f%%）  已用 %.0f s，预计剩余 %.0f s\n', ...
                pi, N_pts, pi/N_pts*100, elapsed, eta_s);
    end
end

%% 全球统计摘要
n_pass_all   = [global_stats.n_passes];
gap_all      = [global_stats.mean_gap_min];
cov_rate     = mean(n_pass_all > 0) * 100;
mean_revisit = mean(gap_all(n_pass_all > 0));

fprintf('\n  ── 全球覆盖摘要 ──\n');
fprintf('  格点总数       : %d\n',    N_pts);
fprintf('  覆盖率（≥1次过境）: %.1f%%\n', cov_rate);
fprintf('  有覆盖格点均值重访间隔: %.1f min（%.2f h）\n', ...
        mean_revisit, mean_revisit/60);
fprintf('  最大重访间隔   : %.1f min（%.2f h）\n', ...
        max(gap_all), max(gap_all)/60);
end
