classdef TimespanConfig
% TIMESPANCONFIG  仿真时段参数
%
% 使用 STK UTCG 格式字符串指定仿真起止时刻。
% UTCG 格式：'DD Mon YYYY HH:MM:SS.mmm'
% 示例：'21 Mar 2024 00:00:00.000'
%
% t_start / t_stop 用于 MATLAB 模式（由 sim_matlab 转为儒略日 JD）
% 和 STK 模式（直接传入 STK COM 接口）。

    properties
        % 仿真开始时刻（STK UTCG 格式）
        t_start (1,1) string = "21 Mar 2024 00:00:00.000"

        % 仿真结束时刻（UTCG 格式）
        % 默认与 t_start 间隔 24 小时（一个完整回归周期）
        t_stop (1,1) string = "22 Mar 2024 00:00:00.000"

        % 时间步长（秒）— 仅 MATLAB 模式传播器使用
        % 10 s 在 550 km 轨道下位置误差 < 0.1 km，无需缩短
        time_step (1,1) double {mustBePositive} = 10
    end

    properties (Dependent)
        % 仿真时长（小时）— 只读，自动从 t_start / t_stop 计算
        duration_h
    end

    methods
        function h = get.duration_h(obj)
            % 用 juliandate 解析，单位天，再转小时
            % 避免 datetime InputFormat 受系统 locale 影响导致解析失败
            jd0 = obj.utcg_to_jd(obj.t_start);
            jd1 = obj.utcg_to_jd(obj.t_stop);
            h   = (jd1 - jd0) * 24;
        end
    end

    methods (Static, Access = private)
        function jd = utcg_to_jd(utcg_str)
        % UTCG_TO_JD  将 STK UTCG 字符串解析为儒略日（JD）
        % 格式：'DD Mon YYYY HH:MM:SS.mmm'，例如 '21 Mar 2024 00:00:00.000'
            month_map = containers.Map( ...
                {'Jan','Feb','Mar','Apr','May','Jun', ...
                 'Jul','Aug','Sep','Oct','Nov','Dec'}, ...
                num2cell(1:12));
            tok = regexp(strtrim(char(utcg_str)), ...
                '^(\d+)\s+(\w+)\s+(\d+)\s+(\d+):(\d+):([\d.]+)$', ...
                'tokens', 'once');
            if isempty(tok)
                error('TimespanConfig:badFormat', ...
                    '无法解析时间字符串："%s"\n期望格式：DD Mon YYYY HH:MM:SS.mmm', ...
                    utcg_str);
            end
            d  = str2double(tok{1});
            m  = month_map(tok{2});
            y  = str2double(tok{3});
            hr = str2double(tok{4});
            mn = str2double(tok{5});
            sc = str2double(tok{6});
            jd = juliandate(datetime(y, m, d, hr, mn, sc));
        end
    end

end
