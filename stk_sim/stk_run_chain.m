function chain_results = stk_run_chain(root, scenario, sats, cov_area, cfg)
% STK_RUN_CHAIN  编队簇内卫星基线统计（STK 12.6）
%
% 【用途说明】
%   本函数只统计簇内基线（编队内三颗卫星之间的距离）。
%   簇内基线是 TDOA（到达时差）定位的关键参数：
%     - 基线越长，TDOA 定位精度越高（角分辨率 ∝ λ/B）
%     - 当前构型：沿迹基线 150 km，法向基线 80 km
%     - 等效基线（均方根）≈ sqrt(150²+80²)/√2 ≈ 122km
%
%   簇间基线（不同编队之间的距离）对单星座的侦察定位没有直接意义，
%   多编队协同定位是另一个研究课题，本仿真不涉及，故不输出。

arguments
    root     (1,1)   %#ok<INUSA>
    scenario (1,1)   %#ok<INUSA>
    sats     (1,:) cell
    cov_area (1,1)   %#ok<INUSA>
    cfg  (1,1) SimConfig
end

fprintf('  编队簇内基线统计...\n');
N_sat = numel(sats);

% 按簇分组
clusters = struct();
for si = 1:N_sat
    nm   = sats{si}.InstanceName;
    tok  = regexp(nm, '(?<=C)\d+', 'match', 'once');
    if isempty(tok), continue; end
    cl_key = sprintf('C%s', tok);
    if ~isfield(clusters, cl_key)
        clusters.(cl_key) = {};
    end
    clusters.(cl_key){end+1} = si;
end

cl_names = fieldnames(clusters);
N_cl     = numel(cl_names);

% 统计簇内基线
intra_bl  = [];
pair_rows = {};   % {sat_i, sat_j, bl_km, cl_name}

for ci = 1:N_cl
    members = clusters.(cl_names{ci});
    for a = 1:numel(members)
        for b = a+1:numel(members)
            si = members{a};
            sj = members{b};
            bl = estimate_baseline_raan(sats{si}, sats{sj}, cfg);
            intra_bl(end+1) = bl; %#ok<AGROW>
            pair_rows{end+1} = {sats{si}.InstanceName, sats{sj}.InstanceName, ...
                                 bl, cl_names{ci}}; %#ok<AGROW>
        end
    end
end

chain_results.intra_baseline_km = intra_bl;
chain_results.mean_intra_km     = mean(intra_bl, 'omitnan');
chain_results.max_intra_km      = max(intra_bl);
chain_results.N_sat             = N_sat;
chain_results.N_clusters        = N_cl;
% 兼容字段
chain_results.mean_baseline_km  = chain_results.mean_intra_km;
chain_results.max_baseline_km   = chain_results.max_intra_km;
chain_results.mean_inter_km     = NaN;   % 不再计算簇间基线
chain_results.p_dual_pct        = NaN;
chain_results.p_triple_pct      = NaN;

% 导出 CSV（只输出簇内基线，明确用途）
csv_file = fullfile(cfg.output.output_dir, sprintf('编队基线分析_%02d簇.csv', cfg.constellation.N_clusters));
fid = fopen(csv_file, 'w', 'n', 'UTF-8');
fwrite(fid, uint8([239 187 191]), 'uint8');
fprintf(fid, '=== 编队簇内基线分析（TDOA定位参数）===\n');
fprintf(fid, '说明：基线越长TDOA定位精度越高（角分辨率∝λ/B）\n');
fprintf(fid, '卫星_i,卫星_j,基线(km),所属簇\n');
for k = 1:numel(pair_rows)
    r = pair_rows{k};
    fprintf(fid, '%s,%s,%.1f,%s\n', r{1}, r{2}, r{3}, r{4});
end
fprintf(fid, '\n汇总,均值基线(km),最大基线(km)\n');
fprintf(fid, '簇内基线,%.1f,%.1f\n', chain_results.mean_intra_km, chain_results.max_intra_km);
fclose(fid);
chain_results.csv_file = csv_file;

fprintf('  簇内基线：均值%.0fkm，最大%.0fkm（%d对）\n', ...
        chain_results.mean_intra_km, chain_results.max_intra_km, numel(intra_bl));
fprintf('  编队基线已导出：%s\n', csv_file);
end
