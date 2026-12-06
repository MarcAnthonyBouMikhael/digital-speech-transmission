function rx = transmit_bits(bits, modulation, channel, ebn0dB)
% TRANSMIT_BITS  Send bits through a symbol-rate complex-baseband channel.
%
% Inputs:
%   bits       - Binary payload.
%   modulation - 'BPSK' or 'QPSK'.
%   channel    - 'AWGN' or 'Rayleigh' (Rayleigh fading plus AWGN).
%   ebn0dB     - Eb/N0 in dB; +Inf selects a noiseless channel.
%
% Output:
%   rx         - Detected bits after coherent compensation and demodulation.
%
% Symbols have unit energy. The receiver has perfect channel knowledge.

    % 1. Generate the transmitted constellation symbols

    validateattributes(ebn0dB, {'numeric'}, {'real', 'scalar', 'nonnan'});
    [s, k] = psk_modulate(bits, modulation);

    % 2. Model the propagation channel

    % For AWGN alone the channel gain is 1. For Rayleigh fading, an
    % independent complex Gaussian coefficient is drawn per symbol.
    % Dividing by sqrt(2) makes its average power E[|h|^2] equal to 1.
    switch lower(char(channel))
        case 'awgn'
            h = 1;

        case 'rayleigh'
            h = (randn(size(s)) + 1i * randn(size(s))) / sqrt(2);

        otherwise
            error('transmit_bits:Channel', 'Choose AWGN or Rayleigh.');
    end

    % 3. Add white Gaussian noise at the specified Eb/N0

    if ebn0dB == Inf

        % The noiseless case is used to verify exact end-to-end operation
        % and perfect channel-phase compensation.
        y = h .* s;

    else

        if ~isfinite(ebn0dB)
            error('transmit_bits:SNR', 'Use finite Eb/N0 or +Inf.');
        end

        % With Es = 1 and k bits per symbol, Eb = Es/k.
        % Convert dB to linear Eb/N0 to obtain the noise density N0.
        N0 = 1 / (k * 10^(ebn0dB / 10));

        % The real and imaginary noise components each have variance N0/2.
        % Apply the channel model y = h*s + w at the symbol sampling instant.
        w = sqrt(N0 / 2) * (randn(size(s)) + 1i * randn(size(s)));
        y = h .* s + w;
    end

    % 4. Compensate the channel and demodulate

    % Multiplication by conj(h) removes the phase of h. For h ~= 0,
    % conj(h)*y = |h|^2*(y/h), so both give the same decision quadrant.
    % The multiplication avoids unstable division during deep fades.
    rx = psk_demodulate(conj(h) .* y, modulation, numel(bits));

end
