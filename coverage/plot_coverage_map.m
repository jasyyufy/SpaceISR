function fig = plot_coverage_map(grid_stats, center_lat, center_lon, radius, N_cl, N_sat, source_tag, output_dir)
% PLOT_COVERAGE_MAP  绘制区域/全球网格点覆盖质量地图（双子图）
%
% 左图：平均重访间隔（min），越小越绿；
% 右图：过境次数（次/天），越大越绿。
% MATLAB 和 STK 两种仿真模式共用此函数。
%
% 输入：
%   grid_stats (1,N) struct  — 格点覆盖统计（calc_grid_coverage / compute_grid_access）
%                              需含字段 .lat .lon .mean_gap_min .n_passes
%   center_lat      (1,1) double  — 分析区域中心纬度（度）
%   center_lon      (1,1) double  — 分析区域中心经度（度）
%   radius     (1,1) double  — 分析区域半径（度），全球分析传 Inf 或 90
%   N_cl       (1,1) double  — 簇数
%   N_sat      (1,1) double  — 卫星总数
%   source_tag (1,:) char    — 数据来源标签，如 'MATLAB J2' 或 'STK 精确'
%   output_dir    (1,1) string  — 图片保存目录

arguments
    grid_stats (1,:) struct
    center_lat      (1,1) double
    center_lon      (1,1) double
    radius     (1,1) double
    N_cl       (1,1) double {mustBePositive}
    N_sat      (1,1) double {mustBePositive}
    source_tag (1,:) char   = 'MATLAB'
    output_dir    (1,1) string = "."
end

lat_pts = [grid_stats.lat]';
lon_pts = [grid_stats.lon]';
gap_pts = [grid_stats.mean_gap_min]';
n_pts   = double([grid_stats.n_passes]');

fig = figure('Name', sprintf('区域覆盖地图（%d簇，%s）', N_cl, source_tag), ...
             'Position', [50, 30, 1100, 500]);

subplot(1,2,1);
plot_fom_bar(gap_pts, lat_pts, lon_pts, center_lat, center_lon, radius, ...
             sprintf('平均重访间隔（min）  中心: %.0f°N %.0f°E', center_lat, center_lon), ...
             '平均重访间隔（min）', false);   % false = 越小越绿

subplot(1,2,2);
plot_fom_bar(n_pts, lat_pts, lon_pts, center_lat, center_lon, radius, ...
             '过境次数（次/天）', '过境次数', true);   % true = 越大越绿

sgtitle(fig, sprintf('区域覆盖质量分布（%d簇 %d颗，%s）  深绿=好  深红=差', ...
                     N_cl, N_sat, source_tag), 'FontWeight', 'bold');
set(findall(fig, 'Type', 'axes'), 'Toolbar', []);

if ~exist(output_dir, 'dir'), mkdir(output_dir); end
saveas(fig, fullfile(output_dir, sprintf('图1_覆盖地图_%02d簇.png', N_cl)));
end
