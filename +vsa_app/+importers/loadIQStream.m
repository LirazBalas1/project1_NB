function reader = loadIQStream(filename, opts)
%LOADIQSTREAM Open a binary I/Q file as a chunked reader.
%
% reader = vsa_app.importers.loadIQStream(filename, opts)
%
% Returns an IQStreamReader (handle class) with methods:
%   chunk = reader.read(N)        % next N samples as IQSignal (or fewer)
%   reader.reset()                % rewind to start (after any header)
%   total = reader.totalSamples()
%   reader.close()
%
% Supports BIN/DAT only (interleaved IQ/QI, signed/unsigned int, float).
% For CSV/TXT/MAT/HEX use loadIQ.

    if nargin < 2 || isempty(opts), opts = struct(); end
    reader = vsa_app.importers.IQStreamReader(filename, opts);
end
