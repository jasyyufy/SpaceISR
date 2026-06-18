function stk_plot_comparison(all_R, cfg)
% STK_PLOT_COMPARISON  多规模编队星座 STK 仿真结果对比图
%
% 输入：
%   all_R — (1×M) struct 数组，每元素为一个规模的结果，含字段：
%              N_clusters, cov_results, access_results, chain_results
%   cfg   — cfg struct，含字段：output_dir, baseline_along, baseline_cross

arguments
    all_R (1,:) struct
    cfg  (1,1) SimConfig
end

M = numel(all_R);
if M < 2
    fprintf('  至少需要2个规模的结果才能绘制对比图\n');
    return;
end

N_vals       = [all_R.N_clusters];
ncov3_vals   = arrayfun(@(r) mean(r.cov_results.ncov3_pct, 'omitnan'), all_R);
gap_vals     = arrayfun(@(r) r.cov_results.mean_gap_min, all_R);
area_vals    = arrayfun(@(r) r.cov_results.monitored_area_km2 / 1e7, all_R);
rev_vals     = arrayfun(@(r) r.access_results.gp_stats(1).mean_gap_h, all_R);
bl_vals      = arrayfun(@(r) r.chain_results.mean_baseline_km, all_R);

figure('Name', '多规模STK仿真结果对比', 'Position', [50, 50, 1600, 500]);

subplot(1,5,1);
bar(N_vals, ncov3_vals, 'FaceColor', [0.3 0.6 0.9]);
xlabel('簇数');  ylabel('%');  title('三星共视率（N=3）');
xticks(N_vals);  grid on;

subplot(1,5,2);
bar(N_vals, rev_vals, 'FaceColor', [0.9 0.5 0.2]);
xlabel('簇数');  ylabel('小时');  title('P1平均重访间隔');
xticks(N_vals);  grid on;

subplot(1,5,3);
bar(N_vals, area_vals, 'FaceColor', [0.4 0.75 0.4]);
xlabel('簇数');  ylabel('×10⁷ km²');  title('三星可监视面积');
xticks(N_vals);  grid on;

subplot(1,5,4);
bar(N_vals, gap_vals, 'FaceColor', [0.7 0.3 0.7]);
xlabel('簇数');  ylabel('min');  title('区域平均重访间隔');
xticks(N_vals);  grid on;

subplot(1,5,5);
bar(N_vals, bl_vals, 'FaceColor', [0.6 0.4 0.2]);
xlabel('簇数');  ylabel('km');  title('平均卫星对基线');
xticks(N_vals);  grid on;

sgtitle(sprintf('三星编队星座规模对比（沿迹基线%.0fkm，法向基线%.0fkm）', ...
                cfg.constellation.baseline_along, cfg.constellation.baseline_cross), 'FontWeight', 'bold');
saveas(gcf, fullfile(cfg.output.output_dir, 'stk_fig_comparison.png'));
fprintf('  对比图已保存：%s/stk_fig_comparison.png\n', cfg.output.output_dir);
end
