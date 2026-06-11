function Z_complex = resonatorSum(fre_Hz, fr_Hz, Q, RoverQ, direction)
% Internal processing note.
%
% Internal processing note.
% Internal processing note.

fre_Hz = fre_Hz(:).';
fre_Hz(fre_Hz == 0) = eps;
fr_Hz = fr_Hz(:);
Q = Q(:);
RoverQ = RoverQ(:);

Z_complex = zeros(size(fre_Hz));
R = Q .* RoverQ;
direction = lower(string(direction));

for i = 1:numel(fr_Hz)
    fr = fr_Hz(i);
    qi = Q(i);
    Ri = R(i);
    denom = 1 - 1i*qi*(fr./fre_Hz - fre_Hz./fr);

    switch direction
        case "transverse"
            % Internal processing note.
            Z_complex = Z_complex + Ri ./ denom .* fr ./ fre_Hz;

        case "longitudinal"
            % Internal processing note.
            Z_complex = Z_complex + Ri ./ denom;

        otherwise
            error('Unknown direction: %s.', direction);
    end
end

Z_complex = Z_complex(:);
end
