function plot_all(t_hr, cl_vis, area_inst, gp_stats, cep_stats, cfg, output_dir, grid_stats)
% PLOT_ALL  纯 MATLAB 仿真完整图集（V3.2）
%
%   图1：区域覆盖质量地图         → plot_coverage_map（与 STK 共用）
%   图2：六地面点过境统计柱状图    → plot_groundpoint_stats（与 STK 共用）
%   图3：编队侦察可见性 + 覆盖面积时序
%   图4：TDOA CEP50 时序与分布

arguments (Input)
    t_hr      (1,:) double
    cl_vis    (:,:) logical
    area_inst (1,:) double
    gp_stats  (:,1) struct
    cep_stats (1,1) struct
    cfg       (1,1) SimConfig
    output_dir   (1,1) string
    grid_stats = []
end
consts = Constants();
R_E = consts.R_E;
SIGMA_T = consts.SIGMA_T;


N_cl  = cfg.constellation.N_clusters;
N_sat = N_cl * 3;
od    = char(output_dir);

%% ── 图1：覆盖质量地图 ───────────────────────────────────────────────────
if ~isempty(grid_stats)
    if cfg.coverage.global_coverage
        % 全球分析：使用椭圆投影全球地图
        % 覆盖圆地心角直径（度），用于等比例缩放散点
        % rho = arccos(R_E·cos(el)/(R_E+h)) - el（精确球面几何公式）
        rho_rad = acos(R_E * cosd(cfg.coverage.elev_min) / (R_E + cfg.constellation.orbit_height)) ...
                  - deg2rad(cfg.coverage.elev_min);
        coverage_diameter_deg = rad2deg(rho_rad) * 2;
        plot_global_coverage_map(grid_stats, N_cl, N_sat, 'MATLAB J2解析', output_dir, coverage_diameter_deg);
    else
        % 区域分析：使用局部散点图
        plot_coverage_map(grid_stats, cfg.coverage.center_lat, cfg.coverage.center_lon, ...
                          cfg.coverage.radius, N_cl, N_sat, 'MATLAB J2解析', output_dir);
    end
else
    % 无格点数据，回退到六地面点
    plot_coverage_map(gp_stats, cfg.coverage.center_lat, cfg.coverage.center_lon, ...
                      20, N_cl, N_sat, 'MATLAB J2解析', output_dir);
end

%% ── 图2：六地面点统计（公用）────────────────────────────────────
plot_groundpoint_stats(gp_stats, N_cl, N_sat, 'MATLAB J2解析', output_dir);

%% ── 图3：编队可见性时序 + 覆盖面积时序（MATLAB 独有）─────────────
fig3 = figure('Name', sprintf('三星编队覆盖时序（%d簇）', N_cl), ...
              'Position', [50, 50, 1400, 600]);

subplot(2,1,1);
stairs(t_hr, sum(cl_vis,1), 'b-', 'LineWidth', 1.5);
hold on;
fill([t_hr, fliplr(t_hr)], [any(cl_vis,1)*0.5, zeros(1,numel(t_hr))], ...
     [0.8 0.9 1], 'FaceAlpha', 0.4, 'EdgeColor', 'none');
ylabel('三星共视簇数');  xlabel('时间（小时）');
title(sprintf('编队侦察可见性时序（%d簇%d颗，目标P1 %.0f°N %.0f°E）', ...
              N_cl, N_sat, cfg.coverage.center_lat, cfg.coverage.center_lon));
ylim([0, N_cl+0.5]);  grid on;

subplot(2,1,2);
plot(t_hr, area_inst/1e7, 'k-', 'LineWidth', 1.2);
hold on;
yline(mean(area_inst)/1e7, 'r--', 'LineWidth', 1.5, ...
      'Label', sprintf('时均 %.2e km²', mean(area_inst)));
ylabel('编队覆盖面积（×10⁷ km²）');  xlabel('时间（小时）');
title('可监视区域面积时序');  grid on;

% 多普勒定位 CEP（若定位模块运行且有数据）
if cfg.features.localization && isfield(cep_stats, 'cep_dop') && ~all(isnan(cep_stats.cep_dop(:)))
    figure('Name', sprintf('单星多普勒定位 CEP（%d簇）', N_cl), ...
           'Position', [60, 60, 900, 400], 'Color', 'white');
    cep_dkm = min(cep_stats.cep_dop, [], 1, 'omitnan') / 1e3;
    plot(t_hr, cep_dkm, 'm-', 'LineWidth', 1.2); hold on;
    yline(25, 'r--', '25 km'); yline(10, 'g--', '10 km');
    xlabel('仿真时间（h）'); ylabel('CEP50（km）');
    title(sprintf('单星多普勒定位 CEP50（最优卫星）  %d簇', N_cl));
    grid on; ylim([0, 50]);
    if ~isempty(od)
        saveas(gcf, fullfile(od, sprintf('图5_多普勒CEP_%02d簇.png', N_cl)));
    end
end

sgtitle(fig3, sprintf('三星编队星座覆盖性能（沿迹基线%.0fkm，法向基线%.0fkm）', ...
                cfg.constellation.baseline_along, cfg.constellation.baseline_cross), 'FontWeight', 'bold');
set(findall(fig3,'Type','axes'), 'Toolbar', []);
saveas(fig3, fullfile(od, sprintf('图3_覆盖时序_%02d簇.png', N_cl)));

%% ── 图4：TDOA/FDOA CEP50（定位仿真启用时）──────────────────────
if cfg.features.localization && isfield(cep_stats,'cep50_m') && ...
   isnumeric(cep_stats.cep50_m) && any(~isnan(cep_stats.cep50_m))

    fig4 = figure('Name', 'TDOA/FDOA定位精度', 'Position', [50, 150, 1400, 400]);

    subplot(1,2,1);
    cep_km   = cep_stats.cep50_m / 1e3;
    vis_mask = ~isnan(cep_km);
    plot(t_hr(vis_mask), cep_km(vis_mask), 'b.', 'MarkerSize', 4);
    hold on;
    yline(cep_stats.median_m/1e3, 'r--', 'LineWidth', 2, ...
          'Label', sprintf('中位 %.0fm', cep_stats.median_m));
    yline(0.5, 'g--', 'LineWidth', 1.5, 'Label', '500m');
    yline(0.2, 'm--', 'LineWidth', 1.5, 'Label', '200m');
    xlabel('时间（小时）');  ylabel('CEP_{50}（km）');
    title(sprintf('TDOA/FDOA定位CEP50时序（%d簇，σ_t=%.0fns）', N_cl, SIGMA_T*1e9));
    ylim([0, 2]);  grid on;

    subplot(1,2,2);
    valid = cep_stats.cep50_m(~isnan(cep_stats.cep50_m));
    histogram(valid/1e3, 20, 'FaceColor', [0.3 0.5 0.8], 'EdgeColor', 'white');
    hold on;
    xline(cep_stats.median_m/1e3, 'r--', 'LineWidth', 2);
    xline(0.5, 'g--');  xline(0.2, 'm--');
    xlabel('CEP_{50}（km）');  ylabel('频次');
    title('CEP50分布（三星编队过境时段）');  grid on;

    set(findall(fig4,'Type','axes'), 'Toolbar', []);
    saveas(fig4, fullfile(od, sprintf('图4_CEP_%02d簇.png', N_cl)));
end  % localization 图4
end
