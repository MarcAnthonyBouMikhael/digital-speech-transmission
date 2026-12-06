function xr = reconstruct(t, x_sample, fs)
% RECONSTRUCT  Recover a band-limited waveform from its samples.
%
% Inputs:
%   t        - Desired output time vector, beginning at the first sample.
%   x_sample - Uniformly spaced input samples.
%   fs       - Input sampling frequency, in Hz.
%
% Output:
%   xr       - Reconstructed waveform evaluated at t.
%
% The finite record is treated as periodic, with period N/fs for N samples.
% Do not repeat the endpoint of a period when constructing the input.

    % 1. Prepare the reconstruction grid

    validateattributes(t, {'numeric'}, {'real', 'finite', 'vector', 'nonempty'});
    validateattributes(x_sample, {'numeric'}, {'finite', 'vector', 'nonempty'});
    validateattributes(fs, {'numeric'}, {'scalar', 'real', 'finite', 'positive'});

    t = double(t(:).');
    x = double(x_sample(:).');

    if any(diff(t) <= 0)
        error('reconstruct:Grid', 'T must strictly increase.');
    end

    % Express times in units of the input sampling period Ts = 1/fs.
    n = numel(x);
    u = (t - t(1)) * fs;

    if n == 1 || isscalar(t)
        xr = repmat(x(1), size(t));
        return;
    end

    % 2. Reconstruct on an evenly spaced output grid

    % When the output grid is an integer refinement of the input grid,
    % FFT interpolation efficiently evaluates the periodic sinc interpolant.
    step = u(2) - u(1);
    mult = round(1 / step);

    if mult >= 1 && n * mult <= max(4 * numel(t), 4 * n) && ...
            max(abs(u - (0:numel(t)-1) / mult)) <= 64 * eps(max(1, u(end)))

        % interpft preserves the frequency coefficients and handles the
        % Nyquist bin of an even-length input record.
        if mult == 1
            dense = x;
        else
            dense = interpft(x, n * mult);
        end

        % Periodic indexing also covers reconstruction across boundaries.
        xr = dense(1 + mod(0:numel(t)-1, numel(dense)));

    else

        % 3. Reconstruct on a general time grid

        % For arbitrary times, evaluate the periodic sinc weights directly.
        % Work in blocks to avoid allocating an excessively large matrix.
        xr = zeros(size(t));
        block = max(1, floor(5e5 / n));

        for first = 1:block:numel(t)
            ix = first:min(first + block - 1, numel(t));

            % Each row contains the distance from an output instant to
            % every input sample, measured in sampling periods.
            d = bsxfun(@minus, mod(u(ix).', n), 0:n-1);
            w = sin(pi * d) ./ (n * sin((pi / n) * d));

            % Split the even-length Nyquist component equally between
            % the positive and negative frequencies.
            if mod(n, 2) == 0
                w = w .* cos((pi / n) * d);
            end

            % At integer sample locations, substitute the exact limiting
            % values of the kernel to avoid division by zero.
            nodes = abs(d - round(d)) <= 8 * eps(max(1, n));
            w(nodes) = double(mod(round(d(nodes)), n) == 0);

            % Sum the weighted samples for every instant in this block.
            xr(ix) = (w * x(:)).';
        end
    end

    % 4. Return the reconstructed signal

    % Suppress small imaginary round-off terms for real input signals.
    if isreal(x)
        xr = real(xr);
    end

end
