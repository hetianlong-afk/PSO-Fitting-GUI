function Wfit = wakeFromParameters(x, fr_Hz, t_s, direction)
% Internal processing note.
% x = [A1,Q1,A2,Q2,...]
% Internal processing note.
%
% Internal processing note.

n = numel(fr_Hz);
Wfit = zeros(size(t_s));
direction = lower(string(direction));

for i = 1:n
    A = x(2*i-1);
    Q = x(2*i);
    fr = fr_Hz(i);
    coef_Im = sqrt(max(0, 1 - 1/(4*Q^2)));
    coef_phase = 2*pi*fr*coef_Im*t_s;

    switch direction
        case "transverse"
            % Internal processing note.
            Wfit = Wfit + A .* exp(-pi*fr/Q*t_s) .* sin(coef_phase);

        case "longitudinal"
            % Internal processing note.
            % W_parallel = -A exp(-pi fr t / Q) *
            %              [cos(coef_phase) - 1/sqrt(4Q^2-1) sin(coef_phase)]
            if Q <= 0.5
                error('The longitudinal wake formula requires Q > 0.5. Current Q = %.6g.', Q);
            end
            Wfit = Wfit - A .* exp(-pi*fr/Q*t_s) .* ...
                (cos(coef_phase) - 1/sqrt(4*Q^2 - 1) .* sin(coef_phase));

        otherwise
            error('Unknown direction: %s.', direction);
    end
end
end
