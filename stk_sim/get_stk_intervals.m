function ivl = get_stk_intervals(access_obj, scenario, epoch_dn)
% GET_STK_INTERVALS  从 STK Access 对象提取时间区间（相对场景Epoch的秒数）
%
% 经调试确认（STK 12.6）：
%   ComputedAccessIntervalTimes 返回 IAgIntervalCollection
%   IAgIntervalCollection 没有 Item 方法，正确迭代方式：
%     ToArray() 或 GetArray() → 返回 cell array {start1, stop1, start2, stop2, ...}
%   或者直接用 DataProvider 'Access Data' 读取

arguments
    access_obj (1,1)
    scenario   (1,1)
    epoch_dn   (1,1) double
end

ivl = zeros(0, 2);

%% 方法1：ComputedAccessIntervalTimes → ToArray()
try
    col  = access_obj.ComputedAccessIntervalTimes;
    n    = col.Count;
    if n == 0, return; end

    % IAgIntervalCollection 用 ToArray() 返回展平的 cell
    % 格式：{start1, stop1, start2, stop2, ...}
    arr  = col.ToArray();
    if iscell(arr) && numel(arr) >= 2*n
        ivl = zeros(n, 2);
        for k = 1:n
            ivl(k,1) = (utcg2datenum(char(arr{2*k-1})) - epoch_dn) * 86400;
            ivl(k,2) = (utcg2datenum(char(arr{2*k  })) - epoch_dn) * 86400;
        end
        return;
    end
catch
end

%% 方法2：DataProvider 'Access Data'（传原始 COM 时间对象）
% Exec(raw,raw) 在 UTCG 模式下成功，顶层 DataSets 直接有数据
try
    accessDP = access_obj.DataProviders.Item('Access Data') ...
                         .Exec(scenario.StartTime, scenario.StopTime);

    % 先试顶层 DataSets
    if accessDP.DataSets.Count > 0
        starts_raw = accessDP.DataSets.GetDataSetByName('Start Time').GetValues();
        stops_raw  = accessDP.DataSets.GetDataSetByName('Stop Time').GetValues();
        if ~isempty(starts_raw)
            n = numel(starts_raw);
            ivl = zeros(n, 2);
            for k = 1:n
                ivl(k,1) = (utcg2datenum(char(starts_raw{k})) - epoch_dn) * 86400;
                ivl(k,2) = (utcg2datenum(char(stops_raw{k}))  - epoch_dn) * 86400;
            end
            return;
        end
    end

    % 再试 Intervals 集合
    n_ivl = accessDP.Intervals.Count;
    if n_ivl > 0
        ivl = zeros(n_ivl, 2);
        for k = 0:n_ivl-1
            seg = accessDP.Intervals.Item(cast(k,'int32'));
            t_s = cell2mat(seg.DataSets.GetDataSetByName('Start Time').GetValues());
            t_e = cell2mat(seg.DataSets.GetDataSetByName('Stop Time').GetValues());
            ivl(k+1,1) = (utcg2datenum(char(t_s(1))) - epoch_dn) * 86400;
            ivl(k+1,2) = (utcg2datenum(char(t_e(1))) - epoch_dn) * 86400;
        end
        return;
    end
catch ME
    if ~contains(ME.message, 'No data', 'IgnoreCase', true)
        fprintf('    警告：Access 数据读取异常：%s\n', ME.message);
    end
end
end
