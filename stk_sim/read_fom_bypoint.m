function [vals, lat_vec, lon_vec] = read_fom_bypoint(fom, scenario, ~)
% READ_FOM_BYPOINT  读取 STK FOM 的逐格点静态数据及格点坐标
%
% 返回：
%   vals    — (N×1) double，FOM 值（如重访间隔秒数）
%   lat_vec — (N×1) double，格点纬度（度）；读取失败时为空
%   lon_vec — (N×1) double，格点经度（度）；读取失败时为空
%
% 'Value By Point' DataProvider 的数据集包含：
%   [0] Latitude  — 格点纬度
%   [1] Longitude — 格点经度
%   [2] FOM 值    — 重访间隔/响应时间等（单位由 FOM 类型决定）

arguments
    fom      (1,1)
    scenario (1,1)  %#ok<INUSA>
    ~
end

vals    = NaN;
lat_vec = [];
lon_vec = [];

%% 'Value By Point'（Fixed DP，格点逐条）
try
    dp  = fom.DataProviders.Item('Value By Point');
    res = dp.Exec();
    n_ds = res.DataSets.Count;

    lat_raw = [];
    lon_raw = [];
    val_raw = [];

    for k = 0:n_ds-1
        try
            ds_k = res.DataSets.Item(cast(k, 'int32'));
            nm   = lower(ds_k.ElementName);
            raw  = ds_k.GetValues();
            if isempty(raw), continue; end
            data = cell2mat(raw);

            if contains(nm, 'lat')
                lat_raw = data;
            elseif contains(nm, 'lon')
                lon_raw = data;
            else
                % 第一个非坐标数据集即为 FOM 值
                if isempty(val_raw)
                    val_raw = data;
                    fprintf('    FOM 数据集："%s"，格点数=%d，范围=[%.2f, %.2f]\n', ...
                            ds_k.ElementName, numel(data), min(data), max(data));
                end
            end
        catch
            continue;
        end
    end

    if ~isempty(val_raw)
        vals    = val_raw(:);
        lat_vec = lat_raw(:);
        lon_vec = lon_raw(:);
        return;
    end
catch
end

%% 'Overall Value' fallback（全局单值）
try
    dp2  = fom.DataProviders.Item('Overall Value');
    res2 = dp2.Exec();
    for k = 0:res2.DataSets.Count-1
        try
            ds_k = res2.DataSets.Item(cast(k, 'int32'));
            nm   = lower(ds_k.ElementName);
            if ~contains(nm, 'lat') && ~contains(nm, 'lon')
                raw  = ds_k.GetValues();
                if ~isempty(raw)
                    vals = cell2mat(raw);
                    return;
                end
            end
        catch
        end
    end
catch
end

fprintf('    警告：FOM 数据读取失败\n');
end
