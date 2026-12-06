function bits = psk_demodulate(z, modulation, payloadLength)
% PSK_DEMODULATE  Recover bits from the compensated PSK constellation.
%
% Inputs:
%   z             - Received symbols after channel compensation.
%   modulation    - 'BPSK' or 'QPSK'.
%   payloadLength - Optional original number of transmitted bits.
%
% Output:
%   bits          - Estimated binary payload.

    % 1. Make hard decisions at the constellation boundaries

    z = z(:).';

    switch upper(char(modulation))

        case 'BPSK'

            % The nearest BPSK point is determined by the sign of the
            % real component. A negative value corresponds to bit 1.
            bits = real(z) < 0;

        case 'QPSK'

            % Detect the sign of I and Q independently to recover
            % both Gray-coded bits. Serialize each pair in its original order.
            decisions = [real(z)<0; imag(z)<0];
            bits = decisions(:).';

        otherwise
            error('psk_demodulate:Mode', 'Choose BPSK or QPSK.');

    end

    % 2. Remove any padding added by the modulator

    % Keeping exactly the original payload length also handles odd-length
    % QPSK inputs and prevents padding from affecting the measured BER.
    if nargin >= 3
        validateattributes(payloadLength, {'numeric'}, ...
            {'integer', 'scalar', 'nonnegative', '<=', numel(bits)});
        bits = bits(1:payloadLength);
    end

end
