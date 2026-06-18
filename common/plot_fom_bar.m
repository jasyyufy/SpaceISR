function plot_fom_bar(vals, lat_vec, lon_vec, center_lat, center_lon, radius_deg, title_str, cbar_label, higher_is_better)
% PLOT_FOM_BAR  在地图坐标系中绘制 FOM 格点分布（地图散点图）
%
% 颜色规则（统一标准，对两个子图一致）：
%   深绿 = 最好   浅绿/黄 = 较好   橙/红 = 较差   深红 = 最差
%
%   higher_is_better = true  → 值越大越绿（过境次数：次数多=绿=好）
%   higher_is_better = false → 值越小越绿（重访间隔：间隔短=绿=好）
%
% 使用 RdYlGn 颜色表（MATLAB 内置）：红→黄→绿，语义直观。
%
% 输入：
%   vals             — (N×1) double，FOM 格点值
%   lat_vec          — (N×1) double，各格点纬度（度）
%   lon_vec          — (N×1) double，各格点经度（度）
%   center_lat       — (1×1) double，分析区域中心纬度（原 lat_c）
%   center_lon       — (1×1) double，分析区域中心经度（原 lon_c）
%   radius_deg       — (1×1) double，分析区域半径（度）
%   title_str        — (1×1) string，子图标题
%   cbar_label       — (1×1) string，颜色条标签
%   higher_is_better — (1×1) logical，true=值越大越绿，false=值越小越绿

if nargin < 8,  cbar_label       = title_str; end
if nargin < 9,  higher_is_better = true;       end

valid_mask = ~isnan(vals(:));
if ~any(valid_mask)
    text(0.5, 0.5, '无数据', 'HorizontalAlignment', 'center', 'Units', 'normalized');
    title(title_str);
    return;
end

% ── 分析区域边界圆 ────────────────────────────────────────────
theta    = linspace(0, 2*pi, 361);
cos_lat  = max(cosd(center_lat), 0.1);
lon_ring = center_lon + radius_deg * sin(theta) ./ cos_lat;
lat_ring = center_lat + radius_deg * cos(theta);
plot(lon_ring, lat_ring, 'k-', 'LineWidth', 1.5); hold on;
plot(center_lon, center_lat, 'k+', 'MarkerSize', 12, 'LineWidth', 2);

% ── 格点散点（颜色→FOM值）────────────────────────────────────
v_plot = vals(valid_mask);
% 散点直径等比例对应覆盖圆在当前坐标轴的大小
% 覆盖圆直径≈ rho*2，这里用区域半径 radius_deg 的 2 倍近似（区域图中覆盖圆 ≈ 区域大小量级）
ax_cur  = gca;
xlims   = get(ax_cur, 'XLim');
fig_pos = get(gcf, 'Position');
ax_pos  = get(ax_cur, 'Position');
ax_w_px = ax_pos(3) * fig_pos(3);
px_per_deg  = ax_w_px / (xlims(2) - xlims(1));
% 覆盖圆直径：550km轨道/5°仰角约37°，但区域图缩放后按实际数据范围动态算
% 此处用 calc_scatter_sz 工具函数统一处理
cov_diam_deg = radius_deg * 2;   % 用分析区域直径近似（格点覆盖圆 < 区域）
% 区域图：XLim 就是真实经度范围（度），可直接用于换算
region_lon_range = xlims(2) - xlims(1);   % 度
if exist('calc_scatter_sz','file') == 2
    sz_scatter = calc_scatter_sz(ax_cur, cov_diam_deg, region_lon_range, gcf) / 16;
else
    diam_pt    = cov_diam_deg * px_per_deg * 0.75;
    sz_scatter = max(4, pi * (diam_pt/2)^2) / 16;
end

% 按值排序：差值（红）在下、好值（绿）在上
if higher_is_better
    [~, sort_idx] = sort(v_plot, 'ascend');
else
    [~, sort_idx] = sort(v_plot, 'descend');  % 值小=好，小值排后=上层
end
scatter(lon_vec(valid_mask(sort_idx)), lat_vec(valid_mask(sort_idx)), sz_scatter, ...
        v_plot(sort_idx), 'filled', ...
        'MarkerFaceAlpha', 0.35, ...
        'MarkerEdgeColor', 'none');

% ── 颜色映射：RdYlGn（红→黄→绿）─────────────────────────────
cmap = rdylgn_colormap(256);
if higher_is_better
    colormap(gca, cmap);
else
    colormap(gca, flipud(cmap));
end

cb = colorbar;
cb.Label.String   = char(cbar_label);
cb.Label.FontSize = 9;

% ── 坐标轴 ────────────────────────────────────────────────────
xlabel('经度（°E）');
ylabel('纬度（°N）');
title(title_str);
grid on;
axis equal;
xlim([center_lon - radius_deg*1.4/cos_lat, center_lon + radius_deg*1.4/cos_lat]);
ylim([center_lat - radius_deg*1.4,         center_lat + radius_deg*1.4]);

% ── 统计注释 ──────────────────────────────────────────────────
txt = sprintf('格点数: %d\n均值: %.1f\n最大: %.1f\n最小: %.1f', ...
              sum(valid_mask), mean(v_plot), max(v_plot), min(v_plot));
text(0.02, 0.97, txt, 'Units', 'normalized', ...
     'VerticalAlignment', 'top', 'FontSize', 8, ...
     'BackgroundColor', [1 1 1 0.75], 'EdgeColor', [0.7 0.7 0.7]);

hold off;
end

% ── RdYlGn 颜色表（11色内插到N色）─────────────────────────────
function cmap = rdylgn_colormap(N)
ctrl = [
    0.70, 0.00, 0.00;
    0.90, 0.10, 0.10;
    0.95, 0.25, 0.25;
    0.20, 0.65, 0.25;
    0.05, 0.50, 0.15;
    0.00, 0.38, 0.10;
];

x_ctrl   = linspace(0, 1, size(ctrl, 1));
x_interp = linspace(0, 1, N);
cmap     = zeros(N, 3);
for ch = 1:3
    cmap(:, ch) = interp1(x_ctrl, ctrl(:, ch), x_interp, 'pchip');
end
cmap = max(0, min(1, cmap));
end
