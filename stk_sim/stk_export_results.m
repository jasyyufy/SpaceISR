function stk_export_results(cfg, cov_results, access_results, chain_results, root)
% STK_EXPORT_RESULTS  导出 STK 仿真结果：图表 + CSV + MAT

arguments
    cfg  (1,1) SimConfig
    cov_results    (1,1) struct
    access_results (1,1) struct
    chain_results  (1,1) struct
    root           = []   % AgStkObjectRoot（用于区域覆盖详情，可不传）
end

N_cl    = cfg.constellation.N_clusters;
output_dir = cfg.output.output_dir;
if ~exist(output_dir, 'dir'), mkdir(output_dir); end

%% ── 获取格点坐标（来自 compute_grid_access 计算结果）─────
center_lat      = cfg.coverage.center_lat;
center_lon      = cfg.coverage.center_lon;
radius_deg = cfg.coverage.radius;

% 格点坐标来自 compute_grid_access（逐格点真实 Access 计算），不使用 STK FOM DataProvider
if isfield(cov_results, 'fom_lat') && ~isempty(cov_results.fom_lat)
    lat_vec = cov_results.fom_lat(:);
    lon_vec = cov_results.fom_lon(:);
else
    % fallback：手动生成格点（近似，可能与 STK 内部格点不完全一致）
    res = 0.5;
    lat_vec = []; lon_vec = [];
    for lat = (center_lat - radius_deg) : res : (center_lat + radius_deg)
        for lon = (center_lon - radius_deg) : res : (center_lon + radius_deg)
            d_lat = lat - center_lat;
            d_lon = (lon - center_lon) * cosd(center_lat);
            if sqrt(d_lat^2 + d_lon^2) <= radius_deg
                lat_vec(end+1) = lat; %#ok<AGROW>
                lon_vec(end+1) = lon; %#ok<AGROW>
            end
        end
    end
    lat_vec = lat_vec(:);
    lon_vec = lon_vec(:);
end
N_grid = numel(lat_vec);

%% ── 图1：网格点覆盖质量地图（公用函数）────────────────────────────
if isfield(cov_results, 'grid_stats') && ~isempty(cov_results.grid_stats)
    % cfg.coverage 是 CoverageConfig 对象，用 try/catch 安全读取属性
    try
        use_global = logical(cfg.coverage.global_coverage);
    catch
        use_global = false;
    end
    if use_global
        plot_global_coverage_map(cov_results.grid_stats, N_cl, 3*N_cl, ...
                                 'STK 精确', string(output_dir));
    else
        plot_coverage_map(cov_results.grid_stats, center_lat, center_lon, radius_deg, ...
                          N_cl, 3*N_cl, 'STK 精确', string(output_dir));
    end
else
    fig_empty = figure('Name', sprintf('区域覆盖分析（N=%d簇）', N_cl), ...
                       'Position', [50, 50, 1100, 500]);
    text(0.5, 0.5, '网格点数据未计算', 'HorizontalAlignment', 'center', ...
         'Units', 'normalized', 'FontSize', 14);
    saveas(fig_empty, fullfile(output_dir, sprintf('图1_覆盖FOM_%02d簇.png', N_cl)));
end

%% ── 图2：地面点过境统计（公用函数）─────────────────────────────
% 将 STK gp_stats 字段名映射为公用函数期望的格式
gp_stk = access_results.gp_stats;
for k_gp = 1:numel(gp_stk)
    gp_stk(k_gp).mean_gap_min = gp_stk(k_gp).mean_gap_h * 60;
    gp_stk(k_gp).max_gap_min  = gp_stk(k_gp).max_gap_h  * 60;
end
plot_groundpoint_stats(gp_stk, N_cl, 3*N_cl, 'STK 精确', string(output_dir));

%% ── CSV：区域覆盖分析 ──────────────────────────────────────────────
csv_cov = fullfile(output_dir, sprintf('区域覆盖分析_%02d簇.csv', N_cl));
f = -1;
try
    f = fopen(csv_cov, 'w', 'n', 'UTF-8');
    fwrite(f, uint8([239 187 191]), 'uint8');  % UTF-8 BOM

    R_E    = 6378.137;
    el_rad = deg2rad(cfg.coverage.elev_min);
    rho    = acos(R_E * cos(el_rad) / (R_E + cfg.constellation.orbit_height)) - el_rad;
    A_sing = 2 * pi * R_E^2 * (1 - cos(rho));

    %-- 第1部分：星座覆盖区域 --
    fprintf(f, '第1部分：星座覆盖区域\n');
    fprintf(f, '分析区域,%.0fN %.0fE 半径%.0f度（约%.0fkm）\n', ...
            cfg.coverage.center_lat, cfg.coverage.center_lon, cfg.coverage.radius, cfg.coverage.radius*111);
    fprintf(f, '\n');
    fprintf(f, '参数,数值,单位,说明\n');
    fprintf(f, '轨道高度,%.0f,km,LEO轨道\n',              cfg.constellation.orbit_height);
    fprintf(f, '最低仰角约束,%.0f,deg,地面站观测仰角下限\n', cfg.coverage.elev_min);
    fprintf(f, '单簇覆盖面积,%.3e,km2,单个编队leader星球冠面积\n', A_sing);
    fprintf(f, '簇内平均基线,%.0f,km,编队内三星均方根基线（TDOA定位关键参数）\n', ...
            chain_results.mean_intra_km);
    fprintf(f, '星座覆盖面积（估算）,%.3e,km2,%d簇leader星球冠并集\n', ...
            cov_results.coverage_area_km2, N_cl);
    fprintf(f, '\n');

    %-- 第2部分：网格点覆盖统计 --
    fprintf(f, '第2部分：区域网格点覆盖统计\n');
    fprintf(f, '说明：区域中心+20个随机格点，leader星Access时序统计\n');
    fprintf(f, '网格点编号,纬度N,经度E,过境次数,均时长min,最小时长min,最大时长min,均重访min,最大重访min\n');

    if isfield(cov_results, 'grid_stats') && ~isempty(cov_results.grid_stats)
        gs = cov_results.grid_stats;
        for gi = 1:numel(gs)
            g = gs(gi);
            fprintf(f, '%s,%.1f,%.1f,%d,%.2f,%.2f,%.2f,%.2f,%.2f\n', ...
                    g.name, g.lat, g.lon, g.n_passes, ...
                    g.mean_dur_min, g.min_dur_min, g.max_dur_min, ...
                    g.mean_gap_min, g.max_gap_min);
        end
    else
        fprintf(f, '网格点数据未计算\n');
    end
catch ME_cov
    fprintf('  警告：区域覆盖分析 CSV 写入出错：%s\n', ME_cov.message);
end
if f ~= -1, fclose(f); end  % 无论是否出错都关闭文件


%% ── CSV：Access 地面点 ─────────────────────────────────────────
% 地面点过境汇总 CSV 和过境详情 CSV 已在 stk_run_access 中导出

%% ── CSV：区域覆盖详情 ─────────────────────────────────────────────
f3 = -1;
try
    f3 = fopen(fullfile(output_dir, sprintf('区域覆盖详情_%02d簇.csv', N_cl)), ...
               'w', 'n', 'UTF-8');
    fwrite(f3, uint8([239 187 191]), 'uint8');

    % 每行一条过境记录：网格点编号,纬度,经度,窗口序号,过境卫星簇,起始(EpSec),结束(EpSec),时长(min)
    fprintf(f3, '网格点编号,纬度N,经度E,窗口序号,过境卫星簇,起始时间(EpSec),结束时间(EpSec),时长(min)\n');

    if isfield(cov_results, 'grid_stats') && ~isempty(cov_results.grid_stats)
        gs = cov_results.grid_stats;
        for gi = 1:numel(gs)
            g = gs(gi);
            if isempty(g.windows)
                fprintf(f3, '%s,%.1f,%.1f,-,-,-,-,-\n', g.name, g.lat, g.lon);
            else
                w = sortrows(g.windows, 1);
                for k = 1:size(w, 1)
                    fprintf(f3, '%s,%.1f,%.1f,%d,C%02d,%.1f,%.1f,%.2f\n', ...
                            g.name, g.lat, g.lon, k, w(k,4), w(k,1), w(k,2), w(k,3)/60);
                end
            end
        end
    else
        fprintf(f3, '网格点覆盖数据未计算\n');
    end
catch ME_f3
    fprintf('  警告：区域覆盖详情写入出错：%s\n', ME_f3.message);
end
if f3 ~= -1, fclose(f3); end
fprintf('  区域覆盖详情已导出：%s\n', fullfile(output_dir, sprintf('区域覆盖详情_%02d簇.csv', N_cl)));


%% ── MAT 备份 ──────────────────────────────────────────────────
save(fullfile(output_dir, sprintf('仿真结果_%02d簇.mat', N_cl)), ...
     'cfg', 'cov_results', 'access_results', 'chain_results');

fprintf('  结果已导出至：%s/\n', output_dir);
end

% ── 辅助：对齐 FOM 数据长度 ──────────────────────────────────────
function v = align_fom(raw, N_grid)
if isempty(raw) || (isnumeric(raw) && isscalar(raw) && isnan(raw))
    v = nan(N_grid, 1);
    return;
end
raw = raw(:);
if numel(raw) >= N_grid
    v = raw(1:N_grid);
else
    v = [raw; nan(N_grid - numel(raw), 1)];
end
end


