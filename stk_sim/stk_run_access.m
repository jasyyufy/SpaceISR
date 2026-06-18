function access_results = stk_run_access(root, scenario, sats, target_pts, cfg)
% STK_RUN_ACCESS  三星编队对六个地面目标点的过境时序分析（STK 12.6）
%
% 输出 access_results.gp_stats(gi) 包含：
%   .id           — 地面点规范编号（与 STK InstanceName 一致）
%   .name         — 地面点中文名称
%   .n_passes     — 过境次数
%   .windows      — (N×4) 各窗口 [start_s, stop_s, dur_s, cluster_id]
%   .mean_dur_min — 平均时长（min）
%   .max_dur_min  — 最大时长（min）
%   .mean_gap_h   — 平均重访间隔（h）
%   .max_gap_h    — 最大重访间隔（h）

arguments
    root       (1,1)
    scenario   (1,1)
    sats       (1,:) cell
    target_pts (1,:) cell
    cfg  (1,1) SimConfig
end

fprintf('  计算三星编队对%d个目标点的过境时序...\n', numel(target_pts));

N_gp  = numel(target_pts);
N_sat = numel(sats);
N_cl  = N_sat / 3;

epoch_dn = utcg2datenum(scenario.StartTime);

% 六个地面点的坐标和中文名称（与 stk_build_scenario 对应）
gp_lats_all = [35,  15,  50,  40,  25,  10];
gp_lons_all = [115, 115, 130,  65, 140,  75];
gp_cn_all   = {'P1 中国中部','P2 南海','P3 东北亚','P4 中亚','P5 西太平洋','P6 印度洋'};
access_results.gp_stats = struct();

for gi = 1:N_gp
    pt      = target_pts{gi};
    pt_name = pt.InstanceName;
    fprintf('  目标点 %d/%d：%s\n', gi, N_gp, pt_name);

    % windows 列：[start_s, stop_s, dur_s, cluster_id]
    win_list = zeros(0, 4);

    for ci = 1:N_cl
        idx1 = 3*(ci-1)+1;

        acc1 = sats{idx1  }.GetAccessToObject(pt);  acc1.ComputeAccess();
        acc2 = sats{idx1+1}.GetAccessToObject(pt);  acc2.ComputeAccess();
        acc3 = sats{idx1+2}.GetAccessToObject(pt);  acc3.ComputeAccess();

        ivl1 = get_stk_intervals(acc1, scenario, epoch_dn);
        ivl2 = get_stk_intervals(acc2, scenario, epoch_dn);
        ivl3 = get_stk_intervals(acc3, scenario, epoch_dn);

        % 三路求交集（三星同时可见）
        ivl123 = interval_intersect(interval_intersect(ivl1, ivl2), ivl3);

        for k = 1:size(ivl123, 1)
            t_s = ivl123(k,1);
            t_e = ivl123(k,2);
            dur = t_e - t_s;
            if dur > 10
                win_list(end+1, :) = [t_s, t_e, dur, ci]; %#ok<AGROW>
            end
        end
    end

    % 合并各簇相连/重叠窗口（stop_i <= start_j 时合并）
    if isempty(win_list)
        merged = zeros(0, 2);
    else
        merged = interval_union(win_list(:, 1:2));   % [M×2] 秒
    end

    n_passes = size(merged, 1);
    if n_passes > 0
        durs_s   = merged(:,2) - merged(:,1);
        mean_dur = mean(durs_s) / 60;
        max_dur  = max(durs_s)  / 60;
        if n_passes > 1
            gaps_s   = merged(2:end,1) - merged(1:end-1,2);  % 真实空档
            mean_gap = mean(gaps_s) / 3600;
            max_gap  = max(gaps_s)  / 3600;
        else
            gaps_s = zeros(0,1);  mean_gap = NaN;  max_gap = NaN;
        end
    else
        durs_s = zeros(0,1);  gaps_s = zeros(0,1);
        mean_dur = 0;  max_dur = 0;  mean_gap = NaN;  max_gap = NaN;
    end

    % windows 格式统一为 [start_s, stop_s, dur_s, 0]（合并后无簇id概念）
    win_merged = [merged, merged(:,2)-merged(:,1), zeros(n_passes,1)];

    access_results.gp_stats(gi).id           = pt_name;
    access_results.gp_stats(gi).idx          = gi;
    access_results.gp_stats(gi).name         = gp_cn_all{min(gi, numel(gp_cn_all))};
    access_results.gp_stats(gi).lat          = gp_lats_all(min(gi, numel(gp_lats_all)));
    access_results.gp_stats(gi).lon          = gp_lons_all(min(gi, numel(gp_lons_all)));
    access_results.gp_stats(gi).n_passes     = n_passes;
    access_results.gp_stats(gi).windows      = win_merged;
    access_results.gp_stats(gi).mean_dur_min = mean_dur;
    access_results.gp_stats(gi).max_dur_min  = max_dur;
    access_results.gp_stats(gi).mean_gap_h   = mean_gap;
    access_results.gp_stats(gi).max_gap_h    = max_gap;

    fprintf('    三星共视：%d窗口，均值%.1fmin，重访均值%.1fh（最大%.1fh）\n', ...
            n_passes, mean_dur, mean_gap, max_gap);
end

access_results.revisit_mean_h = access_results.gp_stats(1).mean_gap_h;
access_results.revisit_max_h  = access_results.gp_stats(1).max_gap_h;
access_results.n_passes_P1    = access_results.gp_stats(1).n_passes;
access_results.epoch_dn       = epoch_dn;  % 场景起始 datenum，供导出时转 UTCG 用
access_results.t_start_utcg   = char(scenario.StartTime);

% 导出过境分析汇总（按地面点）
csv1 = fullfile(cfg.output.output_dir, sprintf('地面点过境分析_%02d簇.csv', cfg.constellation.N_clusters));
fid = fopen(csv1, 'w', 'n', 'UTF-8');
fwrite(fid, uint8([239 187 191]), 'uint8');
fprintf(fid, '=== 地面点过境分析（对6个特定地面点的卫星过境统计）===\n');
    fprintf(fid, '地面点编号,地面点名称,纬度(°N),经度(°E),过境次数/天,平均时长(min),最大时长(min),平均重访(h),最大重访(h)\n');
for gi = 1:N_gp
    g = access_results.gp_stats(gi);
    fprintf(fid, '%s,%s,%.1f,%.1f,%d,%.1f,%.1f,%.2f,%.2f\n', ...
            g.id, g.name, g.lat, g.lon, g.n_passes, g.mean_dur_min, g.max_dur_min, ...
            g.mean_gap_h, g.max_gap_h);
end
fclose(fid);

% 导出过境详情（按地面点分组，按时间顺序逐窗口）
csv2 = fullfile(cfg.output.output_dir, sprintf('地面点过境详情_%02d簇.csv', cfg.constellation.N_clusters));
fid2 = fopen(csv2, 'w', 'n', 'UTF-8');
fwrite(fid2, uint8([239 187 191]), 'uint8');
fprintf(fid2, '=== 地面点过境详情（各地面点按时间顺序的每次过境窗口）===\n');
fprintf(fid2, '地面点编号,地面点名称,纬度(°N),经度(°E),窗口序号,起始时间,结束时间,时长(s)\n');
t_start_jd = epoch_dn - 1721058.5;   % datenum → JD（datenum 以0000-01-00为基准）
% 更准确的转换：JD = datenum + 1721058.5 (修正值)
t_origin = datetime(epoch_dn, 'convertFrom', 'datenum');
for gi = 1:N_gp
    g = access_results.gp_stats(gi);
    for k = 1:size(g.windows, 1)
        w = g.windows(k,:);
        t_start_str = epsec_to_datetime(w(1), t_origin);
        t_end_str   = epsec_to_datetime(w(2), t_origin);
        fprintf(fid2, '%s,%s,%.1f,%.1f,%d,%s,%s,%.0f\n', ...
                g.id, g.name, g.lat, g.lon, k, ...
                t_start_str{1}, t_end_str{1}, w(3));
    end
end
fclose(fid2);

fprintf('  Access 数据已导出：%s\n', csv1);
fprintf('  过境详情已导出：%s\n', csv2);
end
