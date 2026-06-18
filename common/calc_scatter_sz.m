function sz = calc_scatter_sz(ax, coverage_diameter_deg, lon_range_deg, fig)
% CALC_SCATTER_SZ  计算 scatter/scatterm 的 sz，使散点直径等比例对应覆盖圆
%
% scatter 的 sz 参数是点面积（pt²），不是直径。本函数将覆盖圆直径（度）
% 换算为对应 sz 值，使散点在图上的视觉直径 ≈ 覆盖圆投影到图上的直径。
%
% 参数说明：
%   coverage_diameter_deg — 覆盖圆直径，单位"度"（地心角），不是 km
%     理由：scatter/scatterm 的坐标轴单位是度，sz 的物理尺寸需要
%           用坐标轴单位（度）换算，而非物理距离（km）
%     计算：diameter_deg = 2 × rad2deg(rho)，其中
%           rho = acos(R_E × cos(el_min) / (R_E+h)) − el_min（弧度）
%     示例：h=550km，el=5° → diameter ≈ 37°（= 4117 km 地面弧长）
%
%   lon_range_deg — 坐标轴对应的经度范围（度）
%     等经纬度矩形投影：XLim = [-180,180]，lon_range = 360
%     worldmap（Robinson 投影）：XLim 是投影内部坐标（非度），
%       应传入 360（全球图固定值），由本函数直接用 figure 宽度换算
%     区域图：传入实际经度范围，如 radius×2 对应的度数
%
% 输入：
%   ax                   (1,1)        — 目标坐标轴句柄
%   coverage_diameter_deg (1,1) double — 覆盖圆直径（度，地心角）
%   lon_range_deg        (1,1) double — 坐标轴经度跨度（度），默认 360
%   fig                  (1,1)        — 图形句柄，默认 gcf
%
% 输出：
%   sz (1,1) double — scatter sz 参数（pt²）

arguments (Input)
    ax                    (1,1)
    coverage_diameter_deg (1,1) double {mustBePositive}
    lon_range_deg         (1,1) double {mustBePositive} = 360
    fig                   (1,1) = gcf
end

arguments (Output)
    sz (1,1) double
end

% 强制刷新布局
drawnow('nocallbacks');

% axes 归一化宽度 → 像素宽度
fig_pos  = get(fig, 'Position');     % [x y w h]，px
ax_pos   = get(ax,  'Position');     % [x y w h]，归一化
ax_w_px  = ax_pos(3) * fig_pos(3);  % axes 宽度（px）

% 每度对应的像素数（用传入的经度范围，不用 XLim，避免 worldmap 投影坐标问题）
px_per_deg = ax_w_px / lon_range_deg;

% 覆盖圆直径对应的像素数
diam_px = coverage_diameter_deg * px_per_deg;

% px → pt（MATLAB 默认 96 dpi 屏幕，1 px = 72/96 pt）
diam_pt = diam_px * (72 / 96);

% sz = 圆面积（pt²）
sz = pi * (diam_pt / 2)^2;

% 限制在合理范围，避免极小（不可见）或极大（撑满整图）
sz = max(4, min(sz, 1e7));
end
