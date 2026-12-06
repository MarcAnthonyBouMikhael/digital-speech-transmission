function [t_sample, x_sample] = sample(t, xt, fs)
% SAMPLE  Sample a signal described by tabulated time and amplitude values.
%
% Inputs:
%   t   - Time vector of the original signal, in seconds.
%   xt  - Original signal values, one for each element of t.
%   fs  - Desired sampling frequency, in Hz.
%
% Outputs:
%   t_sample - Uniformly spaced sample times, starting at t(1).
%   x_sample - Signal amplitudes at the sample times.
%
% Band-limit the input signal before downsampling to prevent aliasing.

    % 1. Check the inputs and use row vectors

    % A sampling frequency must be positive, and the time axis must have
    % one strictly increasing entry for every signal value.
    validateattributes(fs, {'numeric'}, {'real', 'finite', 'positive', 'scalar'});
    validateattributes(t, {'numeric'}, {'vector', 'real', 'finite', 'nonempty'});
    validateattributes(xt, {'numeric'}, {'vector', 'finite', 'nonempty'});

    t = double(t(:).');
    xt = double(xt(:).');

    if numel(t) ~= numel(xt) || any(diff(t) <= 0)
        error('sample:Grid', 'T and XT must have equal lengths, with T strictly increasing.');
    end

    % A record containing a single value already has its only sample.
    if isscalar(t)
        t_sample = t;
        x_sample = xt;
        return
    end

    % 2. Generate the sampling instants

    % The sampling period is Ts = 1/fs. Keep all instants within the
    % original record. The eps term accounts for endpoint round-off.
    span = (t(end) - t(1)) * fs;
    last = floor(span + 8 * eps(max(1, span)));
    t_sample = t(1) + (0:last) / fs;

    % 3. Read the signal at the new time instants

    % Linear interpolation estimates amplitudes between the original
    % points. Clamping prevents extrapolation if the endpoint rounds up.
    x_sample = interp1(t, xt, min(t_sample, t(end)), 'linear');

end
