function [index, erased] = source_decode(bits, meta)
% SOURCE_DECODE  Recover the quantization indices from a binary payload.
%
% Inputs:
%   bits   - Received bits after channel detection and demodulation.
%   meta   - Source coding method, alphabet, frame sizes and codebook.
%
% Outputs:
%   index  - Recovered 1-based quantization indices; 0 marks an erasure.
%   erased - Logical flag for each structurally invalid frame.
%
% A valid Huffman frame must end at the root and contain the expected
% number of symbols. Some corrupted bitstreams can still satisfy these
% conditions, so structural validation alone cannot detect every error.

    % 1. Check the received payload

    if ~isvector(bits) || any(bits(:) ~= 0 & bits(:) ~= 1)
        error('source_decode:Bits', 'Input must be a binary vector.');
    end

    bits = logical(bits(:).');

    % The total number of received bits must agree with the known frame
    % lengths. Begin with every frame marked as valid.
    if numel(bits) ~= sum(meta.frameBits)
        error('source_decode:Length', 'Payload length disagrees with the frame metadata.');
    end

    erased = false(size(meta.frameCounts));

    % 2. Decode a fixed-length payload

    if strcmp(meta.method, 'fixed')

        % Restore one binary word per column. Multiplying by descending
        % powers of two recovers its integer label; add 1 for MATLAB indices.
        width = ceil(log2(meta.M));
        words = reshape(bits, width, []);
        index = 1 + (2.^(width-1:-1:0)) * double(words);

        % For an alphabet that is not a power of two, some integer labels
        % are unused. If one appears, mark the corresponding frame erased.
        if any(index > meta.M)
            starts = [1, 1+cumsum(meta.frameCounts(1:end-1))];

            for f = 1:numel(starts)
                ix = starts(f) + (0:meta.frameCounts(f)-1);

                if any(index(ix) > meta.M)
                    erased(f) = true;
                    index(ix) = 0;
                end
            end
        end

        return
    end

    % 3. Prepare the Huffman decoder

    % Retrieve the binary tree and allocate a fixed-length output stream.
    % pos tracks the next input bit; first tracks the next output sample.
    tree = meta.model;
    root = tree.root;
    left = tree.left;
    right = tree.right;

    index = zeros(1, sum(meta.frameCounts));
    pos = 1;
    first = 1;

    % 4. Traverse the Huffman tree one frame at a time

    for f = 1:numel(erased)

        % Isolate the current frame using its known number of bits
        % and reserve its expected number of decoded symbols.
        count = meta.frameCounts(f);
        len = meta.frameBits(f);
        frame = bits(pos:pos+len-1);
        ix = first:first+count-1;

        if root <= meta.M

            % A single-symbol alphabet uses a zero for each sample.
            % Any nonzero bit or unexpected frame length is invalid.
            if any(frame) || len ~= count
                erased(f) = true;
            else
                index(ix) = root;
            end

        else

            symbols = zeros(1, count);
            used = 0;
            node = root;

            % Read the frame from left to right. A 0 follows the left
            % child and a 1 follows the right child of the current node.
            for b = 1:len
                if frame(b)
                    node = right(node);
                else
                    node = left(node);
                end

                % Reaching a leaf completes one codeword. Store the
                % decoded symbol and restart at the root for the next word.
                if node <= meta.M
                    used = used + 1;

                    if used > count
                        break;
                    end

                    symbols(used) = node;
                    node = root;
                end
            end

            % Keep the decoded indices only when the frame contains the
            % correct symbol count and finishes on a complete codeword.
            if used == count && node == root
                index(ix) = symbols;
            else
                erased(f) = true;
            end
        end

        % Advance to the next independent frame. An invalid frame
        % stays at zero in index, allowing the receiver to insert silence.
        pos = pos + len;
        first = first + count;
    end

end
