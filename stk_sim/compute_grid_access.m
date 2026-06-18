function grid_stats = compute_grid_access(scenario, root, leader_sats, cfg, epoch_dn)
% COMPUTE_GRID_ACCESS  计算覆盖区域内所有网格点的卫星覆盖时序
%
% 对区域内所有 0.5°×0.5° 网格点逐一计算所有 leader 星的 Access 并合并，
% 输出每个格点的过境次数、时长、重访间隔等完整统计。
%
% 重访间隔 = 前一覆盖窗口结束时刻到下一覆盖窗口开始时刻的时间差。
%
% 关于 STK FOM Time Average Gap = 0 的说明（官方文档确认）：
%   FOM=0 是 STK 对"无法计算"或"无 Access"格点的默认显示值，
%   不代表格点始终被覆盖。本函数通过直接计算 Access 得到真实重访间隔。

arguments
    scenario    (1,1)
    root        (1,1)   %#ok<INUSA>
    leader_sats (1,:) cell
    cfg  (1,1) SimConfig
    epoch_dn    (1,1) double
end

%% 生成格点（全球或区域，与 stk_run_coverage 的 CoverageDefinition 保持一致）
if cfg.coverage.global_coverage
    % 全球等面积格点
    [gp_lats, gp_lons] = gen_global_grid(cfg.coverage.global_lat_step, cfg.coverage.global_lat_limit);
    N_pts = numel(gp_lats);
    fprintf('  全球格点总数：%d 个（纬度步长 %.0f°，等面积经度步长）\n', ...
            N_pts, cfg.coverage.global_lat_step);
else
    % 区域圆形格点
    center_lat = cfg.coverage.center_lat;
    center_lon = cfg.coverage.center_lon;
    rad   = cfg.coverage.radius;
    res   = cfg.coverage.grid_step;
    [gp_lats, gp_lons] = gen_region_grid(center_lat, center_lon, rad, res);
    N_pts = numel(gp_lats);
    fprintf('  区域格点总数：%d 个（%.1f° 分辨率，%.0f° 半径）\n', N_pts, res, rad);
end
fprintf('  计算各格点卫星覆盖时序...\n');

grid_stats(N_pts) = struct('name', '', 'lat', 0, 'lon', 0, 'n_passes', 0, ...
                           'windows', [], 'mean_dur_min', NaN, ...
                           'min_dur_min', NaN, 'max_dur_min', NaN, ...
                           'mean_gap_min', NaN, 'max_gap_min', NaN);

n_report = max(1, floor(N_pts / 20));  % 每 5% 报告一次

for pi = 1:N_pts
    lat = gp_lats(pi);
    lon = gp_lons(pi);
    nm  = sprintf('GRID_%04d', pi);
    if pi == 1, nm = 'GP_CENTER'; end

    %% 创建临时 Target
    pt = scenario.Children.New('eTarget', nm);
    pt.Position.AssignGeodetic(lat, lon, 0);
    try
        ec = pt.AccessConstraints.AddConstraint('eCstrElevationAngle');
        ec.EnableMin = true;
        ec.Min       = cfg.coverage.elev_min;
    catch, end

    %% 计算所有 leader 星的 Access，合并窗口
    win_list = zeros(0, 4);  % [start_s, stop_s, dur_s, cluster_id]
    for ci = 1:numel(leader_sats)
        acc = leader_sats{ci}.GetAccessToObject(pt);
        acc.ComputeAccess();
        ivl = get_stk_intervals(acc, scenario, epoch_dn);
        for k = 1:size(ivl, 1)
            dur = ivl(k,2) - ivl(k,1);
            if dur > 10
                win_list(end+1,:) = [ivl(k,1), ivl(k,2), dur, ci]; %#ok<AGROW>
            end
        end
    end

    if ~isempty(win_list)
        win_list = sortrows(win_list, 1);
        win_list = merge_overlapping(win_list);
    end

    %% 统计
    n_win = size(win_list, 1);
    if n_win > 0
        dur_s    = win_list(:,3);
        mean_dur = mean(dur_s) / 60;
        min_dur  = min(dur_s)  / 60;
        max_dur  = max(dur_s)  / 60;
    else
        mean_dur = 0; min_dur = 0; max_dur = 0;
    end
    if n_win > 1
        % 真实重访间隔：下一窗口开始 - 上一窗口结束
        gaps     = max(win_list(2:end,1) - win_list(1:end-1,2), 0);
        mean_gap = mean(gaps) / 60;
        max_gap  = max(gaps)  / 60;
    else
        mean_gap = NaN; max_gap = NaN;
    end

    grid_stats(pi).name         = nm;
    grid_stats(pi).lat          = lat;
    grid_stats(pi).lon          = lon;
    grid_stats(pi).n_passes     = n_win;
    grid_stats(pi).windows      = win_list;
    grid_stats(pi).mean_dur_min = mean_dur;
    grid_stats(pi).min_dur_min  = min_dur;
    grid_stats(pi).max_dur_min  = max_dur;
    grid_stats(pi).mean_gap_min = mean_gap;
    grid_stats(pi).max_gap_min  = max_gap;

    try, pt.Unload(); catch, end

    if mod(pi, n_report) == 0 || pi == N_pts
        pct = pi / N_pts * 100;
        fprintf('    进度：%d/%d（%.0f%%）\n', pi, N_pts, pct);
    end
end

%% 汇总输出统计
g0 = grid_stats(1);
if cfg.coverage.global_coverage
    fprintf('  ── 全球格点统计（%d 格点）──\n', N_pts);
    fprintf('    首个格点（%.1fN,%.1fE）过境：%d 次/天，均时长 %.1f min，均重访 %.1f min\n', ...
            gp_lats(1), gp_lons(1), g0.n_passes, g0.mean_dur_min, g0.mean_gap_min);
else
    fprintf('  ── 网格点覆盖统计（中心点 %.1fN,%.1fE）──\n', center_lat, center_lon);
    fprintf('    过境次数：%d 次/天\n',         g0.n_passes);
    fprintf('    平均过境时长：%.1f min\n',     g0.mean_dur_min);
    fprintf('    平均重访间隔：%.1f min\n',     g0.mean_gap_min);
    fprintf('    最大重访间隔：%.1f min\n',     g0.max_gap_min);
end

all_mean_gap = [grid_stats.mean_gap_min];
valid_gap    = all_mean_gap(~isnan(all_mean_gap));
fprintf('  ── 全区域格点统计（%d格点）──\n',       N_pts);
fprintf('    均值重访间隔：%.1f min\n', mean(valid_gap));
fprintf('    最大重访间隔：%.1f min\n', max(valid_gap));
end

function merged = merge_overlapping(wins)
% 合并重叠或相邻（≤1秒）的覆盖窗口
merged = wins(1,:);
for k = 2:size(wins,1)
    if wins(k,1) <= merged(end,2) + 1
        merged(end,2) = max(merged(end,2), wins(k,2));
        merged(end,3) = merged(end,2) - merged(end,1);
        merged(end,4) = 0;  % 多簇合并，簇号置0
    else
        merged(end+1,:) = wins(k,:); %#ok<AGROW>
    end
end
end
