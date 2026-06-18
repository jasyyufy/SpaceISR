function fom = get_or_create_fom(root, cov_def, cov_name, fom_name, fm_type, n_val)
% GET_OR_CREATE_FOM  在 CoverageDefinition 下创建或复用 FOM 对象
%
% 支持的 FOM 类型（fm_type）：
%   2 → eFmTimeAverageGap  平均重访间隔（秒）
%   3 → eFmResponseTime    响应时间（秒）
%
% 注：eFmNAssetCoverage（fm_type=0）已从业务逻辑中移除。
%   原因：编队三星基线150km<<覆盖半径2059km，三星覆盖几乎完全重叠，
%   N星同时覆盖率≈单星覆盖率，该指标无物理区分意义。

arguments
    root      (1,1)    %#ok<INUSA>
    cov_def   (1,1)
    cov_name  (1,1) string  %#ok<INUSA>
    fom_name  (1,1) string
    fm_type   (1,1) double {mustBeMember(fm_type, [2, 3])}
    n_val     (1,1) double = 0  %#ok<INUSA>
end

fn = char(fom_name);

% 复用已有 FOM
try
    fom = cov_def.Children.Item(fn);
    return;
catch
end

% 创建 FOM
fom = cov_def.Children.New('eFigureOfMerit', fn);

switch fm_type
    case 2   % Time Average Gap（平均重访间隔）
        fom.SetDefinitionType('eFmTimeAverageGap');
        try, fom.Definition.SetComputeType('eMaximum'); catch, end

    case 3   % Response Time（响应时间）
        fom.SetDefinitionType('eFmResponseTime');
        try, fom.Definition.SetComputeType('eMaximum'); catch, end
end
end
