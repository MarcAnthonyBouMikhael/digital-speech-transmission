function xq = quan(x, thr, levels)
% QUAN  Apply a scalar quantizer with specified thresholds and levels.
%
% Inputs:
%   x      - Signal samples to quantize.
%   thr    - Increasing decision thresholds.
%   levels - Reconstruction amplitudes, one per quantization cell.
%
% Output:
%   xq     - Quantized samples in the same shape as x.
%
% A value equal to a threshold is assigned to the upper cell. Values
% outside the threshold range map to the first or last level.

    % 1. Check the thresholds and reconstruction levels

    % M quantization cells require M-1 internal decision thresholds.
    validateattributes(x, {'numeric'}, {'real', 'finite', 'vector', 'nonempty'});
    validateattributes(levels, {'numeric'}, {'real', 'finite', 'vector', 'nonempty'});

    if ~isempty(thr)
        validateattributes(thr, {'numeric'}, {'real', 'finite', 'vector'});
    end

    thr = double(thr(:).');
    levels = double(levels(:).');

    if numel(levels) ~= numel(thr) + 1 || any(diff(thr) <= 0)
        error('quan:Bins', 'Provide strictly increasing thresholds and one more level.');
    end

    % 2. Identify the cell containing each sample

    % The infinite outer boundaries cover all possible finite amplitudes.
    % histc uses left-closed cells, so a threshold tie selects the upper cell.
    [~, index] = histc(double(x), [-Inf, thr, Inf]);

    % 3. Replace each sample by its reconstruction level

    % Use the selected cell as an index into the level vector, preserving
    % whether the original input was a row or a column.
    xq = reshape(levels(index), size(x));

end
