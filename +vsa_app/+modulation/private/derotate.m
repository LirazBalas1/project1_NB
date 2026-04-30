function out = derotate(samples, fs, fOffsetHz)
%DEROTATE Remove a residual carrier offset from a complex sample stream.

    n = (0:numel(samples)-1).';
    out = samples(:) .* exp(-1j * 2*pi * fOffsetHz / fs * n);
end
