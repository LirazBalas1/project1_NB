function info = parseSampleType(name)
%PARSESAMPLETYPE Convert a sample-type string to (matlabClass, bits, signed, isFloat).
%
% Supports: int8/int12/int14/int16/int24/int32, uint variants, float32/float64.
%
% Returns struct with fields:
%   matlabClass : MATLAB class used for fread (e.g. 'int16', 'bit12').
%   bits        : number of bits per sample.
%   signed      : true for signed types.
%   isFloat     : true for floating-point.
%   isPacked    : true when bits is non-multiple-of-8 (uses 'bitN'/'ubitN').

    name = lower(strtrim(char(name)));

    switch name
        case 'float32'
            info = mk('single', 32, true, true, false);
        case {'float64', 'double'}
            info = mk('double', 64, true, true, false);
        case {'int8','int16','int32'}
            bits = sscanf(name, 'int%d');
            info = mk(name, bits, true, false, false);
        case {'uint8','uint16','uint32'}
            bits = sscanf(name, 'uint%d');
            info = mk(name, bits, false, false, false);
        case 'int12'
            info = mk('bit12', 12, true, false, true);
        case 'int14'
            info = mk('bit14', 14, true, false, true);
        case 'int24'
            info = mk('bit24', 24, true, false, true);
        case 'uint12'
            info = mk('ubit12', 12, false, false, true);
        case 'uint14'
            info = mk('ubit14', 14, false, false, true);
        case 'uint24'
            info = mk('ubit24', 24, false, false, true);
        otherwise
            error('parseSampleType:unknown', ...
                'Unknown SampleType "%s". Supported: int8/12/14/16/24/32, uint variants, float32, float64.', name);
    end
end

function s = mk(cls, bits, signed, isFloat, isPacked)
    s = struct('matlabClass', cls, 'bits', bits, 'signed', signed, ...
               'isFloat', isFloat, 'isPacked', isPacked);
end
