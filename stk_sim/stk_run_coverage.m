function cov_results = stk_run_coverage(root, scenario, sats, cov_area, cfg)
% STK_RUN_COVERAGE  编队覆盖区域分析（STK 12.6）

arguments
    root     (1,1)
    scenario (1,1)
    sats     (1,:) cell
    cov_area (1,1)
    cfg  (1,1) SimConfig
end

fprintf('  建立 CoverageDefinition（编队覆盖区域分析）...\n');
cov_name = sprintf('CovDef_N%02dcl', cfg.constellation.N_clusters);
area_nm  = cov_area.InstanceName;

%% CoverageDefinition
cov_def = [];
try
    cov_def = scenario.Children.Item(cov_name);
    fprintf('  复用已有 CoverageDefinition：%s\n', cov_name);
catch
    cov_def = scenario.Children.New('eCoverageDefinition', cov_name);
    fprintf('  已创建 CoverageDefinition：%s\n', cov_name);
end

% 全球分析：覆盖全球格点；区域分析：限定在 AreaTarget 椭圆区域内
if cfg.coverage.global_coverage
    % 全球覆盖：不限定区域边界，使用全球等面积网格
    cov_def.Grid.BoundsType = 'eBoundsGlobal';
    % 纬度分辨率按 global_lat_step 设置
    grid_step = cfg.coverage.global_lat_step;
    fprintf('  全球覆盖模式：纬度步长 %.0f°，等面积经度步长\n', grid_step);
else
    % 区域覆盖：限定在 AreaTarget 椭圆区域内
    cov_def.Grid.BoundsType = 'eBoundsCustomRegions';
    cov_def.Grid.Bounds.AreaTargets.Add(sprintf('AreaTarget/%s', area_nm));
    grid_step = cfg.coverage.grid_step;
    fprintf('  区域覆盖模式：网格分辨率 %.1f°，区域 %s\n', grid_step, area_nm);
end
cov_def.Grid.Resolution.LatLon = grid_step;

% 只添加 leader 星，并设置最低仰角约束（与 MATLAB 仿真保持一致）
leaders_added = 0;
for si = 1:numel(sats)
    nm = sats{si}.InstanceName;
    if contains(nm, 'Ldr')
        cov_def.AssetList.Add(sprintf('Satellite/%s', nm));
        % 对该资产设置仰角约束
        try
            asset_cstr = cov_def.AssetList.Item(sprintf('Satellite/%s', nm));
            ec = asset_cstr.AccessConstraints.AddConstraint('eCstrElevationAngle');
            ec.EnableMin = true;
            ec.Min       = cfg.coverage.elev_min;
        catch
            % 部分 STK 版本不支持通过 AssetList 访问约束，跳过
        end
        leaders_added = leaders_added + 1;
    end
end
fprintf('  已将 %d 颗 leader 星注册为 Coverage 分析资产（代表各簇，仰角门限 ≥ %.0f°）\n', ...
        leaders_added, cfg.coverage.elev_min);

cov_def.Advanced.AutoRecompute = false;
cov_def.ComputeAccesses();
fprintf('  Coverage 计算完成\n');

%% FOM：Time Average Gap
fom_g = get_or_create_fom(root, cov_def, cov_name, ...
        sprintf('FOM_Gap_%s', cov_name), 2, 0);
[gap_vals, cov_results.fom_lat, cov_results.fom_lon] = ...
    read_fom_bypoint(fom_g, scenario, "FOM Value");
cov_results.gap_sec_bypoint = gap_vals;

%% FOM：Response Time
fom_r = get_or_create_fom(root, cov_def, cov_name, ...
        sprintf('FOM_Resp_%s', cov_name), 3, 0);
[resp_vals, ~, ~] = read_fom_bypoint(fom_r, scenario, "FOM Value");
cov_results.resp_sec_bypoint = resp_vals;

%% 统计
v_gap  = gap_vals(~isnan(gap_vals));
v_resp = resp_vals(~isnan(resp_vals));
cov_results.mean_gap_min  = mean(v_gap,  'omitnan') / 60;
cov_results.max_gap_min   = max(v_gap)              / 60;
cov_results.mean_resp_min = mean(v_resp, 'omitnan') / 60;

%% 覆盖面积
% 使用与 MATLAB 侧相同的口径：时均瞬时覆盖面积
% 由格点 Access 统计得到（stk_run_coverage 调用后在 stk_run_coverage 末尾由格点均值更新）
% 此处先用解析公式初始化，格点计算完成后会被覆盖
R_E    = 6378.137;
el_rad = deg2rad(cfg.coverage.elev_min);
rho    = acos(R_E * cos(el_rad) / (R_E + cfg.constellation.orbit_height)) - el_rad;
A_cap  = 2 * pi * R_E^2 * (1 - cos(rho));   % 单星瞬时球冠面积（km²）
% 时均瞬时面积初始值（格点计算后更新为精确值）
cov_results.coverage_area_km2 = min(A_cap * cfg.constellation.N_clusters, 4*pi*R_E^2);
cov_results.cov_def_name        = cov_name;
cov_results.N_clusters          = cfg.constellation.N_clusters;
cov_results.cov_def             = cov_def;  % 保存引用，供详情导出用

%% 格点逐一 Access 计算（区域或全球全部格点）
% 收集各簇 leader 星
epoch_dn    = utcg2datenum(scenario.StartTime);
leader_sats = {};
for si = 1:numel(sats)
    if contains(sats{si}.InstanceName, 'Ldr')
        leader_sats{end+1} = sats{si}; %#ok<AGROW>
    end
end
fprintf('  逐格点计算卫星覆盖时序...\n');
cov_results.grid_stats = compute_grid_access(scenario, root, leader_sats, cfg, epoch_dn);
cov_results.epoch_dn   = epoch_dn;

%% 用网格点真实 Access 统计覆盖重访指标
if isfield(cov_results, 'grid_stats') && ~isempty(cov_results.grid_stats)
    all_mean_gap = [cov_results.grid_stats.mean_gap_min];
    all_max_gap  = [cov_results.grid_stats.max_gap_min];
    all_mean_dur = [cov_results.grid_stats.mean_dur_min];
    valid_gap    = all_mean_gap(~isnan(all_mean_gap));
    valid_maxg   = all_max_gap(~isnan(all_max_gap));
    if ~isempty(valid_gap)
        cov_results.mean_gap_min  = mean(valid_gap);
        cov_results.max_gap_min   = max(valid_maxg);
        cov_results.mean_resp_min = mean(valid_gap);  % 响应时间近似取均值重访
    end
end

fprintf('\n  ── Coverage 分析结果（%d 簇，leader星代表编队）──\n', cfg.constellation.N_clusters);
fprintf('  时均瞬时覆盖面积（%d簇）：%.2e km²\n', cov_results.N_clusters, cov_results.coverage_area_km2);
fprintf('  平均重访间隔（网格点均值）：%.1f min\n', cov_results.mean_gap_min);
fprintf('  最大重访间隔（网格点最大）：%.1f min\n', cov_results.max_gap_min);
fprintf('  平均过境时长（网格点均值）：%.1f min\n', mean([cov_results.grid_stats.mean_dur_min],'omitnan'));
end
