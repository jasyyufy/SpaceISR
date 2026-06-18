function gp_stats = calc_groundpoint_stats(sat_pos, sats, cfg, t_vec)
% CALC_GROUNDPOINT_STATS  六个典型地面点覆盖统计
%
% 过境定义（与 stk_run_access 对齐）：
%   1. 过境条件：同一簇三颗星同时可见（由 cluster_visibility 实现）
%   2. 窗口合并：各簇独立计算三星共视窗口后，对所有簇的窗口取时间并集
%               （一个窗口的结束时间 ≤ 另一个窗口的开始时间时合并）
%   3. 过境次数：合并后的独立窗口数
%   4. 重访间隔：相邻合并窗口之间的真实空档（stop_k → start_{k+1}）
%
% 输入：
%   sat_pos (N_sat,N_t,3) double — 各卫星 ECEF 坐标（km）
%   sats    (N_sat,1)     struct — 卫星参数（含 cluster_id, role）
%   params  (1,1)         struct — 仿真参数（含 ground_points, gp_names,
%                                  elev_min, time_step）
%   t_vec   (1,N_t)       double — 时间向量（JD）
%
% 输出：
%   gp_stats (6,1) struct，字段：
%     id, name, lat, lon, vis_any, n_passes,
%     dur_s, mean_dur_min, min_dur_min, max_dur_min,
%     gaps_min, mean_gap_min, max_gap_min, p3_pct

arguments
    sat_pos (:,:,:) double
    sats    (:,1)   struct
    cfg    (1,1)   SimConfig
    t_vec   (1,:)   double {mustBeNonempty}
end
gp = GroundPoints();
dt = cfg.timespan.time_step / 86400;


gps      = gp.coords;
gp_ids   = gp.ids;
gp_names = gp.names;
time_step     = dt * 86400;

gp_stats = struct();

for gi = 1:size(gps, 1)
    T_e = lla2ecef_custom(gps(gi,1), gps(gi,2), 0);

    % cl_vis(ci,k)=true：第 ci 簇三颗星在第 k 时刻同时可见
    [cl_vis, ~, ~] = cluster_visibility(sat_pos, sats, T_e, cfg.coverage.elev_min);

    % 天线波束二次过滤：在仰角满足的基础上，进一步检查天线波束覆盖
    % cluster_visibility 用仰角判断（地面视角），天线波束从卫星视角补充约束
    if isfield(cfg.constellation, 'antenna') && cfg.constellation.antenna.half_angle < 90
        cl_ids_inner = unique([sats.cluster_id]);
        for ci_inner = 1:numel(cl_ids_inner)
            cl_idx_inner = find([sats.cluster_id] == cl_ids_inner(ci_inner));
            roles_inner  = {sats(cl_idx_inner).role};
            ldr_inner    = cl_idx_inner(strcmp(roles_inner, 'leader'));
            if isempty(ldr_inner), ldr_inner = cl_idx_inner(1); end
            for k = 1:size(sat_pos, 2)
                if cl_vis(ci_inner, k)
                    pos_k = squeeze(sat_pos(ldr_inner(1), k, :));
                    cl_vis(ci_inner, k) = point_in_beam(pos_k, T_e, cfg);
                end
            end
        end
    end
    N_cl = size(cl_vis, 1);

    % ── 各簇分别提取三星共视窗口 ────────────────────────────────────
    all_windows = zeros(0, 2);   % [start_s, stop_s]

    for ci = 1:N_cl
        [starts, stops, ~] = extract_windows(cl_vis(ci,:), time_step);
        if ~isempty(starts)
            all_windows = [all_windows; starts(:), stops(:)]; %#ok<AGROW>
        end
    end

    % ── 合并跨簇相连/重叠窗口（stop_i <= start_j 时合并）─────────────
    merged = interval_union(all_windows);   % [M×2] 秒，M 为合并后窗口数

    % ── 从合并窗口计算统计量 ─────────────────────────────────────────
    if isempty(merged)
        durs_s = zeros(0, 1);
        gaps_s = zeros(0, 1);
    else
        durs_s = merged(:,2) - merged(:,1);          % 各窗口时长（秒）
        if size(merged,1) > 1
            gaps_s = merged(2:end,1) - merged(1:end-1,2); % 真实空档（秒）
        else
            gaps_s = zeros(0, 1);
        end
    end

    % vis_any：保留用于 p3_pct 可见概率（不参与过境统计）
    vis_any = any(cl_vis, 1);

    gp_stats(gi).id            = gp_ids{gi};      % 规范编号，与 STK InstanceName 一致
    gp_stats(gi).name          = gp_names{gi};    % 中文描述名
    gp_stats(gi).lat           = gps(gi, 1);
    gp_stats(gi).lon           = gps(gi, 2);
    gp_stats(gi).vis_any       = vis_any;
    gp_stats(gi).n_passes      = size(merged, 1);
    gp_stats(gi).windows       = merged;           % [M×2] 各窗口 [start_s, stop_s]（EpSec）
    gp_stats(gi).dur_s         = durs_s;
    gp_stats(gi).mean_dur_min  = mean(durs_s) / 60;
    gp_stats(gi).min_dur_min   = min([durs_s; Inf]) / 60;
    gp_stats(gi).max_dur_min   = max([durs_s; 0])   / 60;
    gp_stats(gi).gaps_min      = gaps_s / 60;
    gp_stats(gi).mean_gap_min  = mean(gaps_s) / 60;
    gp_stats(gi).max_gap_min   = max([gaps_s; 0]) / 60;
    gp_stats(gi).p3_pct        = mean(vis_any) * 100;

    fprintf('  %s：过境%d次，平均时长%.1fmin，平均重访%.1fh（最大%.1fh）\n', ...
            gp_names{gi}, size(merged,1), mean(durs_s)/60, ...
            mean(gaps_s)/3600, max([gaps_s;0])/3600);
end
end
