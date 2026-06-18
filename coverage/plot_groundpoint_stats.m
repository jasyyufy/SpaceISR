function fig = plot_groundpoint_stats(gp_stats, N_cl, N_sat, source_tag, output_dir)
% PLOT_GROUNDPOINT_STATS  绘制六个典型地面点过境统计柱状图（三子图）
%
% 子图1：过境次数（次/天）
% 子图2：平均过境时长（min）
% 子图3：重访间隔均值 / 最大值对比（h）
%
% MATLAB 和 STK 两种仿真模式共用此函数，gp_stats 字段需含：
%   .lat .lon .n_passes .mean_dur_min .mean_gap_min .max_gap_min
%
% 输入：
%   gp_stats   (1,6) struct  — 六个地面点覆盖统计
%   N_cl       (1,1) double  — 簇数
%   N_sat      (1,1) double  — 卫星总数
%   source_tag (1,:) char    — 数据来源标签，如 'MATLAB J2' 或 'STK 精确'
%   output_dir    (1,1) string  — 图片保存目录

arguments
    gp_stats   (1,:) struct
    N_cl       (1,1) double {mustBePositive}
    N_sat      (1,1) double {mustBePositive}
    source_tag (1,:) char   = 'MATLAB'
    output_dir    (1,1) string = "."
end

N_gp    = numel(gp_stats);
gp_lats = [gp_stats.lat];
gp_lons = [gp_stats.lon];
gp_cn   = {'中国中部','南海','东北亚','中亚','西太平洋','印度洋'};

% 横坐标标签
xtick_labels = cell(1, N_gp);
for k = 1:N_gp
    xtick_labels{k} = sprintf('%.0f°N,%.0f°E', gp_lats(k), gp_lons(k));
end

% 重访间隔单位（h）
mean_gaps_h = [gp_stats.mean_gap_min] / 60;
max_gaps_h  = [gp_stats.max_gap_min]  / 60;

fig = figure('Name', sprintf('六地面点过境统计（%d簇，%s）', N_cl, source_tag), ...
             'Position', [50, 100, 1400, 560]);

%-- 子图1：过境次数 --%
ax1 = subplot(1,3,1);
bar(ax1, [gp_stats.n_passes], 'FaceColor', [0.3 0.6 0.9]);
xticks(ax1, 1:N_gp);
xticklabels(ax1, xtick_labels);  xtickangle(ax1, 30);
ylabel(ax1, '过境次数（次/天）');
title(ax1, '三星共视过境次数');  grid(ax1, 'on');
add_bar_labels(ax1, [gp_stats.n_passes], gp_cn, N_gp);

%-- 子图2：平均过境时长 --%
ax2 = subplot(1,3,2);
bar(ax2, [gp_stats.mean_dur_min], 'FaceColor', [0.4 0.75 0.4]);
xticks(ax2, 1:N_gp);
xticklabels(ax2, xtick_labels);  xtickangle(ax2, 30);
ylabel(ax2, '时长（min）');
title(ax2, '平均过境窗口时长');  grid(ax2, 'on');
add_bar_labels(ax2, [gp_stats.mean_dur_min], gp_cn, N_gp);

%-- 子图3：重访间隔 --%
ax3 = subplot(1,3,3);
b = bar(ax3, [mean_gaps_h; max_gaps_h]', 'grouped');
b(1).FaceColor = [0.3 0.6 0.9];
b(2).FaceColor = [0.9 0.4 0.3];
xticks(ax3, 1:N_gp);
xticklabels(ax3, xtick_labels);  xtickangle(ax3, 30);
ylabel(ax3, '间隔（小时）');
title(ax3, '重访间隔（均值 / 最大）');
legend(ax3, {'均值','最大值'}, 'Location', 'northwest');
grid(ax3, 'on');
add_bar_labels(ax3, mean_gaps_h, gp_cn, N_gp);

sgtitle(fig, sprintf('六地面点过境统计（%d簇 %d颗卫星，三星共视，%s）', ...
                     N_cl, N_sat, source_tag), 'FontWeight', 'bold');
set(findall(fig, 'Type', 'axes'), 'Toolbar', []);

if ~exist(output_dir, 'dir'), mkdir(output_dir); end
saveas(fig, fullfile(output_dir, sprintf('图2_过境统计_%02d簇.png', N_cl)));
end


% ── 内部辅助：柱状图顶部标中文地点名 ────────────────────────────
function add_bar_labels(ax, vals, labels, N_gp)
if numel(vals) ~= N_gp || numel(labels) ~= N_gp, return; end
y_max = max(vals(~isnan(vals)));
if isempty(y_max) || y_max <= 0, return; end
for k = 1:N_gp
    if ~isnan(vals(k))
        text(ax, k, vals(k) + y_max * 0.03, labels{k}, ...
             'HorizontalAlignment', 'center', ...
             'VerticalAlignment',   'bottom', ...
             'FontSize', 8);
    end
end
end
