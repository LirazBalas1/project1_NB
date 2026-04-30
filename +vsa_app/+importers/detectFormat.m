function fmt = detectFormat(filename)
%DETECTFORMAT Heuristic format detection from extension.
%
% Returns one of: 'csv', 'txt', 'mat', 'bin', 'hex'.
% For unknown/missing extensions, defaults to 'bin'.

    [~, ~, ext] = fileparts(char(filename));
    ext = lower(ext);
    switch ext
        case '.csv'
            fmt = 'csv';
        case {'.txt', '.tsv'}
            fmt = 'txt';
        case '.mat'
            fmt = 'mat';
        case {'.bin', '.dat', '.iq'}
            fmt = 'bin';
        case {'.hex', '.ihex'}
            fmt = 'hex';
        otherwise
            fmt = 'bin';
    end
end
