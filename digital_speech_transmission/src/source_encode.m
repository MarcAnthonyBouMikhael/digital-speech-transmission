function [bits, meta] = source_encode(index, M, method, frameSamples, model)
% SOURCE_ENCODE  Encode quantizer indices using fixed-length or Huffman coding.
%
% Inputs:
%   index        - Quantization level indices, starting at 1.
%   M            - Number of quantization levels.
%   method       - 'fixed' or 'huffman'.
%   frameSamples - Maximum number of source samples in one frame.
%   model        - Optional Huffman codebook learned from symbol counts.
%
% Outputs:
%   bits         - Serialized binary payload.
%   meta         - Alphabet, frame lengths and optional Huffman tree.
%
% Both ends share the metadata without errors. Payload measurements
% exclude this information. Framing limits synchronization loss in Huffman.

    % 1. Prepare the symbol stream and frame boundaries

    validateattributes(index, {'numeric'}, ...
        {'vector', 'integer', '>=', 1, '<=', M, 'nonempty'});
    validateattributes(frameSamples, {'numeric'}, {'scalar', 'integer', 'positive'});

    index = double(index(:).');
    n = numel(index);

    meta.M = M;
    meta.method = lower(char(method));

    % Partition the samples into frames; the last frame may be shorter.
    starts = 1:frameSamples:n;
    ends = [starts(2:end)-1, n];
    meta.frameCounts = ends - starts + 1;

    % 2. Choose the source-coding method

    switch meta.method

        case 'fixed'

            % Each of the M symbols requires ceil(log2(M)) bits.
            % Use a matrix with one column per source symbol.
            width = ceil(log2(M));
            words = false(width, n);

            % Convert the zero-based symbol labels to binary, sending
            % each word's most significant bit first.
            for j = 1:width
                words(j, :) = logical(bitget(uint32(index-1), width-j+1));
            end

            % Serialize the columns and record the payload length
            % expected for every frame.
            bits = words(:).';
            meta.frameBits = width * meta.frameCounts;

        case 'huffman'

            % Learn the empirical distribution if no dictionary is supplied.
            % Huffman coding gives shorter words to more frequent symbols.
            if nargin < 5 || isempty(model)
                counts = accumarray(index(:), 1, [M, 1]).';
                model = huffman_model(counts);
            end

            if model.M ~= M || any(model.lengths(index) == 0)
                error('source_encode:Model', 'Every transmitted symbol needs an assigned word.');
            end

            % Concatenate the variable-length codewords in source order.
            meta.model = model;
            bits = logical([model.words{index}]);

            % Cumulative codeword lengths locate each frame in the
            % serialized payload, even when its words have different lengths.
            offsets = [0, cumsum(model.lengths(index))];
            meta.frameBits = offsets(ends+1) - offsets(starts);

        otherwise
            error('source_encode:Method', 'Choose fixed or Huffman source coding.');

    end

end
