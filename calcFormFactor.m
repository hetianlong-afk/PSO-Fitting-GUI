function [F, phase_ff] = calcFormFactor(tau_s, norm_den_dist, fre_Hz, flag)
% Internal processing note.
% Internal processing note.

if nargin < 4
    flag = 'scalar';
end

fre_Hz = fre_Hz(:);
F = zeros(size(fre_Hz));
phase_ff = zeros(size(fre_Hz));

tau_s = tau_s(:).';
rho = norm_den_dist(:).';
dtau = tau_s(2) - tau_s(1);

for k = 1:numel(fre_Hz)
    fourier_tran = rho .* exp(-1i*2*pi*fre_Hz(k)*tau_s);
    fourier_inte = (2*sum(fourier_tran) - fourier_tran(1) - fourier_tran(end)) * dtau / 2;
    F(k) = abs(fourier_inte);

    switch lower(string(flag))
        case "scalar"
            phase_ff(k) = 0;
        case "full"
            phase_ff(k) = atan2(imag(fourier_inte), real(fourier_inte));
        otherwise
            error('Unknown form-factor flag: %s.', flag);
    end
end
end
