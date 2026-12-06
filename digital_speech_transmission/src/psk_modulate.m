function [s, k] = psk_modulate(bits, modulation)
% PSK_MODULATE  Map a binary payload to BPSK or Gray-coded QPSK symbols.
%
% Inputs:
%   bits       - Binary sequence to transmit.
%   modulation - 'BPSK' or 'QPSK'.
%
% Outputs:
%   s          - Constellation symbols with unit symbol energy.
%   k          - Number of bits represented by each symbol.

    % 1. Prepare the input bits

    if isempty(bits) || ~isvector(bits) || any(bits(:) ~= 0 & bits(:) ~= 1)
        error('psk_modulate:Bits', 'Provide a nonempty binary vector.');
    end

    b = double(bits(:).');

    % 2. Map the bits to the chosen constellation

    switch upper(char(modulation))

        case 'BPSK'

            % One bit per symbol. Map 0 to +1 and 1 to -1 so both
            % real constellation points have unit energy.
            k = 1;
            s = 1 - 2 * b;

        case 'QPSK'

            % Two bits per symbol. Add one zero if the input length
            % is odd, so every symbol has a complete pair.
            k = 2;

            if mod(numel(b), 2)
                b(end+1) = 0;
            end

            % Map the first bit to the in-phase (I) sign and the second
            % to the quadrature (Q) sign. The 1/sqrt(2) normalization
            % gives unit-energy symbols and adjacent labels differ by one bit.
            s = ((1 - 2 * b(1:2:end)) + 1i * (1 - 2 * b(2:2:end))) / sqrt(2);

        otherwise
            error('psk_modulate:Mode', 'Choose BPSK or QPSK.');

    end

end
