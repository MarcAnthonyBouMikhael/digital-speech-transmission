function q = uniform_quantizer(x, M)
% UNIFORM_QUANTIZER  Design a uniform midpoint quantizer for a signal.
%
% Inputs:
%   x - Input samples.
%   M - Number of quantization levels.
%
% Output:
%   q - Structure containing the range, step size, thresholds, levels,
%       quantized samples, symbol indices, probabilities, entropy and MSE.
%
% q.index uses MATLAB indices starting at 1. The fixed-length code
% transmits the corresponding zero-based labels q.index - 1.

    % 1. Determine the input range and quantization step

    validateattributes(M, {'numeric'}, {'scalar', 'integer', '>=', 2, '<=', 65536});
    validateattributes(x, {'numeric'}, {'real', 'finite', 'vector', 'nonempty'});
    x = double(x(:).');

    q.M = M;
    q.low = min(x);
    q.high = max(x);

    % Divide the full amplitude interval into M equally sized cells.
    q.delta = (q.high - q.low) / M;

    % 2. Construct the thresholds and quantize the samples

    if q.delta == 0

        % A constant input needs only one distinct reconstruction value.
        % Retain the declared alphabet size for the encoding stage.
        q.thr = [];
        q.levels = repmat(q.low, 1, M);
        q.values = repmat(q.low, size(x));
        q.index = ones(size(x));

    else

        % Internal cell boundaries occur at integer multiples of delta.
        % Each reconstruction level is located at its cell's midpoint.
        q.thr = q.low + q.delta * (1:M-1);
        q.levels = q.low + q.delta * ((0:M-1) + 0.5);

        % Apply the scalar quantizer and find each output's symbol index.
        q.values = quan(x, q.thr, q.levels);
        [~, q.index] = ismember(q.values, q.levels);
    end

    % 3. Calculate the empirical symbol distribution

    % Count how often every level occurs, then divide by the record length.
    q.counts = accumarray(q.index(:), 1, [M, 1]).';
    q.prob = q.counts / numel(x);

    % Shannon entropy is -sum(p*log2(p)). Exclude zero-probability levels
    % because their contribution is zero and log2(0) is undefined.
    occupied = q.prob > 0;
    q.entropy = -sum(q.prob(occupied) .* log2(q.prob(occupied)));

    % 4. Measure quantization distortion

    % The mean squared difference between the input and output samples
    % allows comparisons between low- and high-resolution quantizers.
    q.mse = mean((x - q.values).^2);

end
