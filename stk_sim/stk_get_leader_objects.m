function leaders = stk_get_leader_objects(sats)
% STK_GET_LEADER_OBJECTS  从卫星对象 cell 数组中提取各簇 leader 星
%
% 输入：
%   sats (N×1) cell — STK 卫星对象数组，元素为 struct，含 .obj 和 .cluster_id、.role
% 输出：
%   leaders (N_cl×1) cell — 各簇 leader 星的 STK 对象

arguments (Input)
    sats (:,1) cell
end

arguments (Output)
    leaders (:,1) cell
end

leaders = {};
for si = 1:numel(sats)
    s = sats{si};
    if isfield(s, 'role') && strcmp(s.role, 'leader')
        leaders{end+1, 1} = s.obj;
    end
end
end
