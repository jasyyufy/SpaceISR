function plot_pass_comparison(file_a, file_b, options)
% PLOT_PASS_COMPARISON  比较两个过境详情 CSV 文件，按时间轴绘制过境窗口对比图
%
% 每个地面点单独一张图。时间轴按 seg_h 小时分段，每段占一行；
% 每行绘制两条平行轨道（A 在上、B 在下），用色块标注各过境窗口。
%
% 颜色含义：
%   蓝色 — 仅 label_a 有（另一方未覆盖）
%   橙色 — 仅 label_b 有（另一方未覆盖）
%   绿色 — 两者均有（时间重叠）
%
% 注意：两种仿真输出文件名相同（地面点过境详情_04簇.csv），需先将其
%       复制并重命名为不同名称，或放入不同目录，再传入本函数。
%
% 用法：
%   plot_pass_comparison( ...
%       'results_matlab/地面点过境详情_04簇.csv', ...
%       'results_stk/地面点过境详情_04簇.csv')
%
%   plot_pass_comparison(file_a, file_b, ...
%       label_a='MATLAB J2', label_b='STK 精确', ...
%       save_fig=true, output_dir='comparison')
%
%   plot_pass_comparison(file_a, file_b, ...
%       points={'P1_35N115E', 'P2_15N115E'})
%
% 输入：
%   file_a  (1,:) char|string — 第一个过境详情 CSV 文件路径
%   file_b  (1,:) char|string — 第二个过境详情 CSV 文件路径
%
% 名值参数（options）：
%   label_a  (1,:) char    — 第一组数据标签，默认 '仿真A'
%   label_b  (1,:) char    — 第二组数据标签，默认 '仿真B'
%   output_dir  (1,:) char    — 图片保存目录，默认 '.'
%   save_fig (1,1) logical — 是否保存为 PNG，默认 false
%   seg_h    (1,1) double  — 每行时间段长度（小时），默认 6
%   points   (1,:) cell    — 只绘制指定地面点编号，默认绘制全部

arguments (Input)
    file_a   (1,:) {mustBeText}
    file_b   (1,:) {mustBeText}
    options.label_a  (1,:) char    = '仿真A'
    options.label_b  (1,:) char    = '仿真B'
    options.output_dir  (1,:) char    = '.'
    options.save_fig (1,1) logical = false
    options.seg_h    (1,1) double  {mustBePositive} = 6
    options.points   (1,:) cell    = {}
end

%% ── 读取 CSV ────────────────────────────────────────────────────────────
data_a = read_pass_csv(file_a);
data_b = read_pass_csv(file_b);

%% ── 确定要绘制的地面点 ──────────────────────────────────────────────────
all_pts = union(fieldnames(data_a), fieldnames(data_b));
if ~isempty(options.points)
    filter_keys = cellfun(@(p) to_fieldname(char(p)), ...
                          options.points, 'UniformOutput', false);
    all_pts = intersect(all_pts, filter_keys);
end
if isempty(all_pts)
    error('plot_pass_comparison:noPoints', ...
          '未找到可绘制的地面点，请检查 points 参数或文件内容。');
end

%% ── 确定全局时间基准 ────────────────────────────────────────────────────
t_min_s = get_global_tmin(data_a, data_b, all_pts);
t_max_s = get_global_tmax(data_a, data_b, all_pts);

seg_s   = options.seg_h * 3600;
t_min_s = floor(t_min_s / seg_s) * seg_s;
t_max_s = ceil(t_max_s  / seg_s) * seg_s;
total_h = (t_max_s - t_min_s) / 3600;
n_rows  = max(1, ceil(total_h / options.seg_h));

%% ── 样式常量 ────────────────────────────────────────────────────────────
CLR_A = [0.22 0.55 0.87];   % 蓝：仿真A
CLR_B = [0.93 0.44 0.23];   % 橙：仿真B
ROW_H = 1.0;                 % 每行总高度

% A 和 B 以行中线（0.5）为界紧贴，互不重叠：
%   A 矩形：中心 = 0.70，半高 = 0.20 → 占 [0.50, 0.90]
%   B 矩形：中心 = 0.30，半高 = 0.20 → 占 [0.10, 0.50]
%   A 下边缘 = B 上边缘 = 0.50（行中线）
BAR_H = 0.20;
Y_A_C = 0.70;   % A 中心相对行底的偏移
Y_B_C = 0.30;   % B 中心相对行底的偏移

if ~exist(options.output_dir, 'dir'), mkdir(options.output_dir); end

%% ── 逐地面点绘图 ────────────────────────────────────────────────────────
for ki = 1:numel(all_pts)
    pt_key = all_pts{ki};
    wins_a = get_wins(data_a, pt_key, t_min_s);
    wins_b = get_wins(data_b, pt_key, t_min_s);
    n_a    = size(wins_a, 1);
    n_b    = size(wins_b, 1);

    % ── 创建图形 ──────────────────────────────────────────────────────
    fig_px_h = max(320, n_rows * 78 + 180);
    fig = figure( ...
        'Name',     sprintf('过境对比：%s', pt_key), ...
        'Position', [80, 60, 1380, fig_px_h], ...
        'Color',    [0.96 0.96 0.96]);

    ax = axes(fig, ...                                %#ok<LAXES>
        'Position',   [0.09, 0.10, 0.85, 0.80], ...
        'Color',      [0.99 0.99 0.99], ...
        'XColor',     [0.30 0.30 0.30], ...
        'YColor',     [0.30 0.30 0.30], ...
        'GridColor',  [0.78 0.78 0.78], ...
        'GridAlpha',  0.70, ...
        'XGrid',      'on', ...
        'YGrid',      'off', ...
        'TickDir',    'out', ...
        'FontSize',   9, ...
        'XLim',       [0, seg_s], ...
        'YLim',       [-0.25, n_rows * ROW_H + 0.25], ...
        'YTick',      []);
    hold(ax, 'on');

    ax.XTick = 0 : 3600 : seg_s;
    % 横轴标注为绝对时刻 HH:MM（基于当前行起始时间）
    % 注：每行起始时间在行绘制循环内设置，此处先留空，循环内更新
    ax.XTickLabel = {};

    % ── 逐行绘制 ──────────────────────────────────────────────────────
    for row = 0:n_rows-1
        y_row  = row * ROW_H;
        seg_t0 = row * seg_s;
        seg_t1 = seg_t0 + seg_s;

        % 行分隔线
        plot(ax, [0, seg_s], [y_row, y_row], ...
             '-', 'Color', [0.72 0.72 0.72], 'LineWidth', 0.6);

        % 行标签（左侧）
        t_label = seg_time_label(t_min_s, row, options.seg_h);
        text(ax, -seg_s * 0.006, y_row + ROW_H * 0.5, t_label, ...
             'HorizontalAlignment', 'right', ...
             'VerticalAlignment',   'middle', ...
             'FontSize', 8, 'FontWeight', 'bold', ...
             'Color', [0.35 0.35 0.35]);

        % 色块：A 固定蓝色，B 固定橙色，不区分重叠
        draw_windows(ax, wins_a, seg_t0, seg_t1, ...
                     y_row + Y_A_C, BAR_H, CLR_A);
        draw_windows(ax, wins_b, seg_t0, seg_t1, ...
                     y_row + Y_B_C, BAR_H, CLR_B);
    end
    % 末尾分隔线
    plot(ax, [0, seg_s], [n_rows*ROW_H, n_rows*ROW_H], ...
         '-', 'Color', [0.72 0.72 0.72], 'LineWidth', 0.6);

    % 横轴刻度标注为绝对时刻 HH:MM（以第一行起始时间为基准）
    n_ticks   = options.seg_h + 1;
    tick_lbls = cell(1, n_ticks);
    for ti = 0:options.seg_h
        t_abs_s = t_min_s + ti * 3600;
        dv      = datevec(t_abs_s / 86400);
        tick_lbls{ti+1} = sprintf('%02d:%02d', dv(4), dv(5));
    end
    ax.XTickLabel = tick_lbls;

    % 轨道标签（右侧，与最后一行对齐）
    y_last_a = (n_rows-1)*ROW_H + Y_A_C;
    y_last_b = (n_rows-1)*ROW_H + Y_B_C;
    text(ax, seg_s * 1.005, y_last_a, options.label_a, ...
         'FontSize', 8, 'Color', CLR_A, ...
         'VerticalAlignment', 'middle', 'HorizontalAlignment', 'left');
    text(ax, seg_s * 1.005, y_last_b, options.label_b, ...
         'FontSize', 8, 'Color', CLR_B, ...
         'VerticalAlignment', 'middle', 'HorizontalAlignment', 'left');

    % ── 统计与图例 ────────────────────────────────────────────────────
    n_only_a = count_exclusive(wins_a, wins_b);
    n_only_b = count_exclusive(wins_b, wins_a);
    n_both   = count_overlapping(wins_a, wins_b);

    ph_a = patch(ax, NaN, NaN, CLR_A, 'FaceAlpha', 0.85, 'EdgeColor', 'none');
    ph_b = patch(ax, NaN, NaN, CLR_B, 'FaceAlpha', 0.85, 'EdgeColor', 'none');
    legend(ax, [ph_a, ph_b], ...
           {sprintf('%s（%d次，独有%d次，与B重叠%d次）', options.label_a, n_a, n_only_a, n_both), ...
            sprintf('%s（%d次，独有%d次，与A重叠%d次）', options.label_b, n_b, n_only_b, n_both)}, ...
           'Location', 'southoutside', 'Orientation', 'horizontal', ...
           'FontSize', 9, 'Box', 'off');

    title(ax, sprintf('过境窗口对比　%s　|　%s: %d次　%s: %d次', ...
                      strrep(pt_key, '_', ' '), ...
                      options.label_a, n_a, options.label_b, n_b), ...
          'FontSize', 11, 'FontWeight', 'bold', 'Color', [0.12 0.12 0.12]);
    xlabel(ax, sprintf('时刻（每行 %g 小时，刻度为第一行绝对时刻 HH:MM）', options.seg_h), ...
           'FontSize', 9, 'Color', [0.40 0.40 0.40]);

    % ── 保存 ──────────────────────────────────────────────────────────
    if options.save_fig
        fn = fullfile(options.output_dir, sprintf('过境对比_%s.png', pt_key));
        exportgraphics(fig, fn, 'Resolution', 150);
        fprintf('  已保存：%s\n', fn);
    end
end
end


% ========================================================================
%  内部辅助函数（仅本文件使用）
% ========================================================================

function wins = get_wins(data, pt_key, t_min_s)

arguments (Input)
    data    (1,1) struct
    pt_key  (1,:) char
    t_min_s (1,1) double
end

arguments (Output)
    wins (:,2) double
end

if isfield(data, pt_key)
    wins = data.(pt_key) - t_min_s;
else
    wins = zeros(0, 2);
end
end


function t_min = get_global_tmin(data_a, data_b, all_pts)

arguments (Input)
    data_a  (1,1) struct
    data_b  (1,1) struct
    all_pts (1,:) cell
end

arguments (Output)
    t_min (1,1) double
end

t_min = Inf;
for k = 1:numel(all_pts)
    pt = all_pts{k};
    if isfield(data_a, pt) && ~isempty(data_a.(pt))
        t_min = min(t_min, min(data_a.(pt)(:,1)));
    end
    if isfield(data_b, pt) && ~isempty(data_b.(pt))
        t_min = min(t_min, min(data_b.(pt)(:,1)));
    end
end
if isinf(t_min), t_min = 0; end
end


function t_max = get_global_tmax(data_a, data_b, all_pts)

arguments (Input)
    data_a  (1,1) struct
    data_b  (1,1) struct
    all_pts (1,:) cell
end

arguments (Output)
    t_max (1,1) double
end

t_max = -Inf;
for k = 1:numel(all_pts)
    pt = all_pts{k};
    if isfield(data_a, pt) && ~isempty(data_a.(pt))
        t_max = max(t_max, max(data_a.(pt)(:,2)));
    end
    if isfield(data_b, pt) && ~isempty(data_b.(pt))
        t_max = max(t_max, max(data_b.(pt)(:,2)));
    end
end
if isinf(t_max), t_max = 86400; end
end


function draw_windows(ax, wins_self, seg_t0, seg_t1, y_c, bar_h, clr)
% 在坐标轴上绘制一组窗口的色块，固定单色，不区分重叠

arguments (Input)
    ax        (1,1)
    wins_self (:,2) double
    seg_t0    (1,1) double
    seg_t1    (1,1) double
    y_c       (1,1) double
    bar_h     (1,1) double {mustBePositive}
    clr       (1,3) double {mustBeInRange(clr, 0, 1)}
end

for wi = 1:size(wins_self, 1)
    ws   = wins_self(wi, 1);
    we   = wins_self(wi, 2);
    ws_c = max(ws, seg_t0);
    we_c = min(we, seg_t1);
    if we_c <= ws_c, continue; end
    x0 = ws_c - seg_t0;
    x1 = we_c - seg_t0;
    patch(ax, [x0 x1 x1 x0], ...
          [y_c-bar_h, y_c-bar_h, y_c+bar_h, y_c+bar_h], ...
          clr, 'FaceAlpha', 0.82, ...
          'EdgeColor', clr * 0.65, 'LineWidth', 0.5);
end
end


function label = seg_time_label(t_min_s, row_idx, seg_h)

arguments (Input)
    t_min_s (1,1) double
    row_idx (1,1) double {mustBeNonnegative}
    seg_h   (1,1) double {mustBePositive}
end

arguments (Output)
    label (1,:) char
end

t_abs_s    = t_min_s + row_idx * seg_h * 3600;
dv         = datevec(t_abs_s / 86400);
elapsed_h  = (t_abs_s - t_min_s) / 3600;
day_offset = floor(elapsed_h / 24);

if day_offset == 0
    label = sprintf('%02d:%02d', dv(4), dv(5));
else
    label = sprintf('+%dd %02d:%02d', day_offset, dv(4), dv(5));
end
end


function tf = has_overlap(ws, we, wins_other)

arguments (Input)
    ws         (1,1) double
    we         (1,1) double
    wins_other (:,2) double
end

arguments (Output)
    tf (1,1) logical
end

if isempty(wins_other)
    tf = false;
    return;
end
tf = any(ws < wins_other(:,2) & we > wins_other(:,1));
end


function n = count_exclusive(wins_self, wins_other)

arguments (Input)
    wins_self  (:,2) double
    wins_other (:,2) double
end

arguments (Output)
    n (1,1) double
end

n = 0;
for k = 1:size(wins_self, 1)
    if ~has_overlap(wins_self(k,1), wins_self(k,2), wins_other)
        n = n + 1;
    end
end
end


function n = count_overlapping(wins_self, wins_other)

arguments (Input)
    wins_self  (:,2) double
    wins_other (:,2) double
end

arguments (Output)
    n (1,1) double
end

n = 0;
for k = 1:size(wins_self, 1)
    if has_overlap(wins_self(k,1), wins_self(k,2), wins_other)
        n = n + 1;
    end
end
end


function key = to_fieldname(str)

arguments (Input)
    str (1,:) {mustBeText}
end

arguments (Output)
    key (1,:) char
end

key = regexprep(char(str), '[^a-zA-Z0-9_]', '_');
if isempty(key) || ~isstrprop(key(1), 'alpha')
    key = ['P_', key];
end
end
