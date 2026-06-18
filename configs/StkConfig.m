classdef StkConfig
% STKCONFIG  STK 联合仿真专用参数
%
% 仅在 SimConfig.mode = 'stk' 时生效。
% 纯 MATLAB 模式下此类的所有字段均被忽略。
%
% 环境要求：
%   - STK 12.6（或更高版本）已安装并激活
%   - Windows 10 / 11（STK COM 接口仅支持 Windows）
%   - MATLAB R2025a 或更高

    properties
        % STK 场景名称
        % 将作为场景文件夹名称保存到 OutputConfig.output_dir 下
        % 只允许 ASCII 字母、数字和下划线（STK 对象命名限制）
        scenario_name (1,1) string = "Formation_Const"

        % 仿真完成后是否关闭 STK 窗口
        %   false（默认）— 保留 STK 窗口，便于查看场景（推荐调试时使用）
        %   true          — 自动关闭 STK（适合批量无人值守运行）
        % 无论取何值，场景文件均会在仿真完成后保存到 output_dir
        cleanup (1,1) logical = false
    end
end
