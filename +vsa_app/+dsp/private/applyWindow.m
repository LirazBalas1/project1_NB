function y = applyWindow(x, w)
%APPLYWINDOW Element-wise multiply x by w with length checks.

    x = x(:);
    w = w(:);
    if numel(w) ~= numel(x)
        error('applyWindow:lengthMismatch', ...
            'Window length %d does not match data length %d.', numel(w), numel(x));
    end
    y = x .* w;
end
