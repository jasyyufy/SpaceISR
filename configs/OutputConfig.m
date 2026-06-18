classdef OutputConfig
% OUTPUTCONFIG  输出控制参数

    properties
        % 结果文件保存目录（不存在时自动创建，支持相对/绝对路径）
        output_dir (1,1) string = "results"
    end
end
