function stk_scale_compare(N_list, cfg)
% STK_SCALE_COMPARE  批量运行多规模 STK 仿真并生成对比图
%
% 输入：
%   N_list — (1×M) double，要对比的簇数列表，元素须属于 {1,2,4,8}
%   cfg    — stk_constellation_sim 的 cfg struct

arguments
    N_list (1,:) double {mustBeMember(N_list, [1, 2, 4, 8])}
    cfg  (1,1) SimConfig
end

fprintf('批量对比模式：%s 簇\n\n', num2str(N_list));

[app, root] = stk_connect();
all_R = struct([]);

try
    for ni = 1:numel(N_list)
        cfg_i = cfg;
        cfg_i.constellation.N_clusters  = N_list(ni);
        cfg_i.constellation.RAAN_spacing = 360 / N_list(ni);
        cfg_i.output.output_dir = fullfile(cfg.output.output_dir, sprintf('N%02dcl', N_list(ni)));
        if ~exist(cfg_i.output.output_dir, 'dir'), mkdir(cfg_i.output.output_dir); end

        fprintf('\n── 仿真 %d/%d：%d簇 ──\n', ni, numel(N_list), N_list(ni));

        [scenario, sats, target_pts, cov_area] = stk_build_scenario(root, cfg_i);
        cov_r    = stk_run_coverage(root, scenario, sats, cov_area, cfg_i);
        acc_r    = stk_run_access(root, scenario, sats, target_pts, cfg_i);
        chain_r  = stk_run_chain(root, scenario, sats, cov_area, cfg_i);
        stk_export_results(cfg_i, cov_r, acc_r, chain_r);

        all_R(ni).N_clusters    = N_list(ni);
        all_R(ni).cov_results   = cov_r;
        all_R(ni).access_results = acc_r;
        all_R(ni).chain_results = chain_r;

        fprintf('[%d簇] 三星共视率：%.1f%%，平均重访：%.1fh，基线：%.0fkm\n', ...
                N_list(ni), ...
                mean(cov_r.ncov3_pct, 'omitnan'), ...
                acc_r.gp_stats(1).mean_gap_h, ...
                chain_r.mean_baseline_km);
    end

    stk_plot_comparison(all_R, cfg);

catch ME
    fprintf('\n!!! 批量仿真出错：%s\n', ME.message);
    if cfg.stk.cleanup
        stk_cleanup(app, root);
    end
    rethrow(ME);
end

if cfg.stk.cleanup
    stk_cleanup(app, root);
end
end
