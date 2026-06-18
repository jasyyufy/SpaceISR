function merged = interval_union(intervals)
% INTERVAL_UNION  计算一组区间的并集（合并重叠/相邻区间）
%
% 对多个簇的过境窗口取并集时使用，与 interval_intersect 配套。
%
% 输入：
%   intervals (N,2) double — 区间矩阵，每行 [start_s, stop_s]（秒）
%                            允许无序、重叠、N=0
% 输出：
%   merged (M,2) double   — 合并后的不重叠区间，按起始时间升序排列

arguments
    intervals (:,2) double
end

merged = zeros(0, 2);
if isempty(intervals), return; end

% 按起始时间排序
ivl = sortrows(intervals, 1);

merged = ivl(1, :);
for k = 2:size(ivl, 1)
    if ivl(k, 1) <= merged(end, 2)
        % 与当前末段重叠或相邻，合并
        merged(end, 2) = max(merged(end, 2), ivl(k, 2));
    else
        merged(end+1, :) = ivl(k, :); %#ok<AGROW>
    end
end
end
