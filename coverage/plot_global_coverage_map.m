function fig = plot_global_coverage_map(grid_stats, N_cl, N_sat, source_tag, output_dir, coverage_diameter_deg)
% PLOT_GLOBAL_COVERAGE_MAP  绘制全球覆盖质量地图（Mapping Toolbox worldmap 投影）
%
% 使用 MATLAB Mapping Toolbox 的 worldmap/scatterm 绘制标准全球二维地图：
%   左图：过境次数（次/天），  绿色=次数多=好
%   右图：平均重访间隔（min），绿色=间隔短=好
%
% 若系统未安装 Mapping Toolbox，自动回退到等经纬度矩形投影。
%
% 输入：
%   grid_stats (1,N) struct  — 全球格点覆盖统计，需含字段
%                              .lat .lon .mean_gap_min .n_passes
%   N_cl       (1,1) double  — 簇数
%   N_sat      (1,1) double  — 卫星总数
%   source_tag (1,:) char    — 数据来源标签（如 'MATLAB J2解析'）
%   output_dir (1,1) string  — 图片保存目录

arguments (Input)
    grid_stats (1,:) struct
    N_cl       (1,1) double  {mustBePositive}
    N_sat      (1,1) double  {mustBePositive}
    source_tag (1,:) char    = 'MATLAB'
    output_dir            (1,1) string  = "."
    % 覆盖圆直径（度，地心角），用于等比例缩放散点
    % 默认按 h=550km、el_min=5° 精确计算：diameter = 2×rad2deg(rho)
    coverage_diameter_deg (1,1) double  {mustBePositive} = 2 * rad2deg(acos(6378.137 * cosd(5) / (6378.137+550)) - deg2rad(5))
end

arguments (Output)
    fig (1,1)
end

%% ── 提取有效格点（过境次数 > 0）────────────────────────────────────────
lat_all = double([grid_stats.lat]');
lon_all = double([grid_stats.lon]');
gap_all = double([grid_stats.mean_gap_min]');
n_all   = double([grid_stats.n_passes]');

valid   = n_all > 0 & ~isnan(gap_all);
lat_pts = lat_all(valid);
lon_pts = lon_all(valid);
gap_pts = gap_all(valid);
n_pts   = n_all(valid);

% 覆盖圆直径（度）= 2 × 地心角 rho，用于等比例缩放散点
% 具体 sz 值在 draw 函数内部根据 axes 实际尺寸动态计算

%% ── 颜色映射（红→黄→绿）────────────────────────────────────────────────
cmap = make_colormap(256);

%% ── 创建图形 ────────────────────────────────────────────────────────────
fig = figure( ...
    'Name',     sprintf('全球覆盖地图（%d簇 %d颗，%s）', N_cl, N_sat, source_tag), ...
    'Position', [40, 60, 1440, 640], ...
    'Color',    'white');

has_mapping = license('test','map_toolbox') && exist('worldmap','file') == 2;

%% ── 左图：过境次数 ──────────────────────────────────────────────────────
subplot(1, 2, 1);
if has_mapping
    draw_worldmap_panel(lat_pts, lon_pts, n_pts, ...
        '过境次数（次/天）', true, cmap, coverage_diameter_deg);
else
    draw_fallback_panel(lat_pts, lon_pts, n_pts, ...
        '过境次数（次/天）', true, cmap, coverage_diameter_deg);
end

%% ── 右图：平均重访间隔 ──────────────────────────────────────────────────
subplot(1, 2, 2);
if has_mapping
    draw_worldmap_panel(lat_pts, lon_pts, gap_pts, ...
        '平均重访间隔（min）', false, cmap, coverage_diameter_deg);
else
    draw_fallback_panel(lat_pts, lon_pts, gap_pts, ...
        '平均重访间隔（min）', false, cmap, coverage_diameter_deg);
end

%% ── 总标题 ──────────────────────────────────────────────────────────────
sgtitle(sprintf('全球覆盖质量分布  ·  %d簇 %d颗  ·  %s  ·  绿色=好  红色=差', ...
    N_cl, N_sat, source_tag), ...
    'FontSize', 12, 'FontWeight', 'bold');

%% ── 保存 ────────────────────────────────────────────────────────────────
if ~exist(output_dir, 'dir'), mkdir(output_dir); end
saveas(fig, fullfile(char(output_dir), sprintf('图1_全球覆盖地图_%02d簇.png', N_cl)));
end


% ── Mapping Toolbox 绘图 ─────────────────────────────────────────────────

function draw_worldmap_panel(lat_pts, lon_pts, val_pts, ttl, higher_better, cmap, coverage_diameter_deg)
% 使用 worldmap + scatterm 绘制标准全球地图投影散点图

arguments (Input)
    lat_pts       (:,1) double
    lon_pts       (:,1) double
    val_pts       (:,1) double
    ttl           (1,:) char
    higher_better (1,1) logical
    cmap          (:,3) double
    coverage_diameter_deg      (1,1) double {mustBePositive} = 37.0
end

% 创建 worldmap 地图轴（Robinson 投影）
ax = worldmap('World');
setm(ax, ...
    'MeridianLabel',  'on', ...
    'ParallelLabel',  'on', ...
    'MLabelLocation', 60, ...
    'PLabelLocation', 30, ...
    'FontSize',       7, ...
    'GLineStyle',     '-', ...
    'GLineWidth',     0.3, ...
    'GColor',         [0.80 0.80 0.80]);

% 陆地填充
try
    land = shaperead('landareas', 'UseGeoCoords', true);
    geoshow(land, 'FaceColor', [0.92 0.92 0.88], 'EdgeColor', 'none');
catch
    % landareas.shp 不可用，用 coast.mat 替代
    try
        coast = load('coast.mat');
        geoshow(coast.lat, coast.long, 'DisplayType', 'line', ...
                'Color', [0.60 0.62 0.65], 'LineWidth', 0.6);
    catch
    end
end

% 海岸线
try
    geoshow('landareas.shp', 'FaceColor', 'none', ...
            'EdgeColor', [0.50 0.52 0.55], 'LineWidth', 0.5);
catch
end

% 颜色归一化
if ~isempty(val_pts)
    v_norm = normalize_vals(val_pts, higher_better);
    n_c    = size(cmap, 1);
    c_idx  = max(1, min(n_c, round(v_norm * (n_c-1)) + 1));
    clr    = cmap(c_idx, :);

    % scatterm：Mapping Toolbox 散点图函数
    % 覆盖圆直径取 worldmap 坐标系下的经度等效角度
    ax  = gca;
    fig = gcf;
    sz = calc_scatter_sz(ax, coverage_diameter_deg, 360, fig);

    % 按值排序：差值（红）在下、好值（绿）在上，避免高值被低值遮盖
    [~, sort_idx] = sort(v_norm, 'ascend');  % 好值排后，最后绘制 = 最上层
    scatterm(lat_pts(sort_idx), lon_pts(sort_idx), sz, clr(sort_idx,:), 'filled', ...
             'MarkerFaceAlpha', 0.35, ...
             'MarkerEdgeColor', 'none');

    % DataTip 自定义（scatterm 不直接支持，跳过）

    % 颜色条
    colormap(gca, cmap);
    caxis([0, 1]);
    cb          = colorbar('Location', 'southoutside');
    cb.FontSize = 8;
    cb.Ticks    = [0, 0.5, 1];
    set_colorbar_labels(cb, val_pts, higher_better);
end

title(ttl, 'FontSize', 10, 'FontWeight', 'bold');
end


% ── 回退：等经纬度矩形投影（无 Mapping Toolbox 时使用）──────────────────

function draw_fallback_panel(lat_pts, lon_pts, val_pts, ttl, higher_better, cmap, coverage_diameter_deg)
% 等经纬度矩形投影散点图（不依赖 Mapping Toolbox）

arguments (Input)
    lat_pts       (:,1) double
    lon_pts       (:,1) double
    val_pts       (:,1) double
    ttl           (1,:) char
    higher_better (1,1) logical
    cmap          (:,3) double
    coverage_diameter_deg      (1,1) double {mustBePositive} = 37.0
end

ax = gca;
set(ax, ...
    'Color',           [0.96 0.97 0.99], ...
    'XColor',          [0.50 0.50 0.50], ...
    'YColor',          [0.50 0.50 0.50], ...
    'GridColor',       [0.80 0.80 0.80], ...
    'GridAlpha',       0.5, ...
    'XGrid',           'on', ...
    'YGrid',           'on', ...
    'XLim',            [-180, 180], ...
    'YLim',            [-90,   90], ...
    'PlotBoxAspectRatio', [2, 1, 1], ...
    'FontSize',        8);
hold(ax, 'on');

% 海岸线
try
    coast = load('coast.mat');
    plot(ax, coast.long, coast.lat, '-', ...
         'Color', [0.55 0.58 0.62], 'LineWidth', 0.7);
catch
end

if ~isempty(val_pts)
    v_norm  = normalize_vals(val_pts, higher_better);
    n_c     = size(cmap, 1);
    c_idx   = max(1, min(n_c, round(v_norm * (n_c-1)) + 1));
    clr_mat = cmap(c_idx, :);

    % XLim 是真实经度范围（等经纬度矩形投影），直接用
    xlims_fb     = get(ax, 'XLim');
    lon_range_fb = xlims_fb(2) - xlims_fb(1);
    sz = calc_scatter_sz(ax, coverage_diameter_deg, lon_range_fb, gcf);

    % 按值排序：差值（红）在下、好值（绿）在上
    [~, sort_idx] = sort(v_norm, 'ascend');
    sc = scatter(ax, lon_pts(sort_idx), lat_pts(sort_idx), sz, ...
                 clr_mat(sort_idx,:), 'filled', ...
                 'MarkerFaceAlpha', 0.35, ...
                 'MarkerEdgeColor', 'none');

    % 数据提示
    val_label = '过境次数（次/天）';
    if ~higher_better, val_label = '重访间隔（min）'; end
    sc.DataTipTemplate.DataTipRows(1).Label = '经度';
    sc.DataTipTemplate.DataTipRows(1).Value = lon_pts(sort_idx);
    sc.DataTipTemplate.DataTipRows(2).Label = '纬度';
    sc.DataTipTemplate.DataTipRows(2).Value = lat_pts(sort_idx);
    sc.DataTipTemplate.DataTipRows(3).Label = val_label;
    sc.DataTipTemplate.DataTipRows(3).Value = val_pts(sort_idx);

    colormap(ax, cmap);
    caxis(ax, [0, 1]);
    cb          = colorbar(ax, 'Location', 'southoutside');
    cb.FontSize = 8;
    cb.Ticks    = [0, 0.5, 1];
    set_colorbar_labels(cb, val_pts, higher_better);
end

ax.XTick      = -180:60:180;
ax.YTick      = -90:30:90;
ax.XTickLabel = {'180°W','120°W','60°W','0°','60°E','120°E','180°E'};
ax.YTickLabel = {'90°S','60°S','30°S','0°','30°N','60°N','90°N'};
xlabel(ax, '经度', 'FontSize', 8);
ylabel(ax, '纬度', 'FontSize', 8);
title(ax, ttl, 'FontSize', 10, 'FontWeight', 'bold');
hold(ax, 'off');
end


% ── 公共辅助函数 ─────────────────────────────────────────────────────────

function v_norm = normalize_vals(val_pts, higher_better)
% 归一化：好值→1（绿），差值→0（红）

arguments (Input)
    val_pts       (:,1) double
    higher_better (1,1) logical
end

arguments (Output)
    v_norm (:,1) double
end

v_min  = prctile(val_pts, 2);
v_max  = prctile(val_pts, 98);
range  = max(v_max - v_min, eps);

if higher_better
    v_norm = (val_pts - v_min) / range;     % 大=好=绿
else
    v_norm = (v_max - val_pts) / range;     % 小=好=绿
end
v_norm = min(max(v_norm, 0), 1);
end


function set_colorbar_labels(cb, val_pts, higher_better)
% 设置 colorbar 刻度标签，左端标差值，右端标好值

arguments (Input)
    cb            (1,1)
    val_pts       (:,1) double
    higher_better (1,1) logical
end

v_min = prctile(val_pts, 2);
v_mid = prctile(val_pts, 50);
v_max = prctile(val_pts, 98);

if higher_better
    cb.TickLabels = {sprintf('%.0f（少）', v_min), ...
                     sprintf('%.0f',       v_mid), ...
                     sprintf('%.0f（多）', v_max)};
else
    cb.TickLabels = {sprintf('%.0f（长）', v_max), ...
                     sprintf('%.0f',       v_mid), ...
                     sprintf('%.0f（短）', v_min)};
end
end


function cmap = make_colormap(n)
% 红→黄→绿颜色映射（索引0=红/差，索引n=绿/好）

arguments (Input)
    n (1,1) double {mustBePositive}
end

arguments (Output)
    cmap (:,3) double
end

t    = linspace(0, 1, n)';
r    = min(1, 2 * (1 - t));
g    = min(1, 2 * t);
b    = zeros(n, 1);
cmap = [r, g, b];
end