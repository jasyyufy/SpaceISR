function ov = interval_intersect(A, B)
% INTERVAL_INTERSECT  计算两个区间集合的交集
%
% 输入：
%   A — (M×2) double，区间集合，每行 [start_s, stop_s]（秒）
%   B — (N×2) double，区间集合，每行 [start_s, stop_s]（秒）
% 输出：
%   ov — (K×2) double，交集区间；无交集时返回 zeros(0,2)

arguments
    A (:,2) double
    B (:,2) double
end

ov = zeros(0, 2);
if isempty(A) || isempty(B), return; end

for i = 1:size(A, 1)
    for j = 1:size(B, 1)
        lo = max(A(i,1), B(j,1));
        hi = min(A(i,2), B(j,2));
        if hi > lo
            ov(end+1, :) = [lo, hi]; %#ok<AGROW>
        end
    end
end
end
