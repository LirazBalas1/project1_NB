function pts = referenceConstellation(scheme)
%REFERENCECONSTELLATION Return unit-average-power constellation points for `scheme`.
%
% scheme : 'BPSK' | 'QPSK' | '8PSK' | '16QAM' | '64QAM' | '256QAM'
%
% Returns column vector of complex points whose mean(|pts|^2) = 1.

    scheme = upper(strtrim(char(scheme)));
    switch scheme
        case 'BPSK'
            pts = [-1; 1];
        case 'QPSK'
            pts = [1+1j; -1+1j; -1-1j; 1-1j] / sqrt(2);
        case '8PSK'
            k = (0:7).';
            pts = exp(1j * 2*pi*k/8);
        case '16QAM'
            pts = qamGrid(4);
        case '64QAM'
            pts = qamGrid(8);
        case '256QAM'
            pts = qamGrid(16);
        otherwise
            error('referenceConstellation:scheme', ...
                'Unknown scheme "%s". Supported: BPSK, QPSK, 8PSK, 16QAM, 64QAM, 256QAM.', scheme);
    end

    % Unit average power
    pts = pts / sqrt(mean(abs(pts).^2));
end

function pts = qamGrid(M)
% Square QAM grid M×M, levels [-(M-1), -(M-3), ..., M-1].
    levels = (-(M-1):2:(M-1));
    [I, Q] = meshgrid(levels, levels);
    pts = I(:) + 1j*Q(:);
end
