package storebackend.construction;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import lombok.RequiredArgsConstructor;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;
import storebackend.entity.User;
import storebackend.repository.UserRepository;
import storebackend.security.JwtUtil;
import storebackend.service.RateLimitService;

import java.nio.charset.StandardCharsets;
import java.util.Locale;
import java.util.UUID;

@RestController
@RequestMapping("/api/construction")
@RequiredArgsConstructor
public class ConstructionSessionController {
    private static final String USERNAME = "[a-zA-Z0-9][a-zA-Z0-9._-]{2,39}";
    private static final String DUMMY_HASH = "$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy";

    private final ConstructionAccountRepository accounts;
    private final UserRepository users;
    private final PasswordEncoder passwords;
    private final JwtUtil jwt;
    private final RateLimitService limits;

    public record Login(@NotBlank @Pattern(regexp = USERNAME) String username,
                        @NotBlank @Size(max = 72) String password) {}
    public record NewAccount(@NotBlank @Pattern(regexp = USERNAME) String username,
                             @NotBlank @Size(min = 12, max = 72) String password) {}
    public record Token(String token) {}
    public record Session(boolean canProvision) {}

    @PostMapping("/login")
    public Token login(@Valid @RequestBody Login input, HttpServletRequest request) {
        String username = normalize(input.username());
        if (!limits.checkIpRateLimit("hisabdar:" + request.getRemoteAddr())
                || !limits.checkEndpointRateLimit("hisabdar-login", username)) {
            throw new ResponseStatusException(HttpStatus.TOO_MANY_REQUESTS);
        }

        checkPasswordLength(input.password());
        var account = accounts.findByUsername(username);
        String hash = account.map(ConstructionAccount::getPasswordHash).orElse(DUMMY_HASH);
        if (!passwords.matches(input.password(), hash) || account.isEmpty()) {
            throw new ResponseStatusException(HttpStatus.UNAUTHORIZED);
        }
        return new Token(jwt.generateConstructionToken(username));
    }

    @GetMapping("/session")
    public Session session(Authentication authentication) {
        return new Session(authentication.getAuthorities().stream()
                .anyMatch(role -> role.getAuthority().equals("ROLE_PLATFORM_ADMIN")));
    }

    @PostMapping("/accounts")
    @ResponseStatus(HttpStatus.CREATED)
    @PreAuthorize("hasRole('PLATFORM_ADMIN')")
    @Transactional
    public void createAccount(@Valid @RequestBody NewAccount input) {
        checkPasswordLength(input.password());
        String username = normalize(input.username());
        if (accounts.existsByUsername(username)) {
            throw new ResponseStatusException(HttpStatus.CONFLICT);
        }

        var owner = new User();
        owner.setName(username);
        owner.setEmail(UUID.randomUUID() + "@hisabdar.invalid");
        owner.setPasswordHash(passwords.encode(UUID.randomUUID().toString()));

        var account = new ConstructionAccount();
        account.setUsername(username);
        account.setOwner(users.save(owner));
        account.setPasswordHash(passwords.encode(input.password()));
        try {
            accounts.saveAndFlush(account);
        } catch (DataIntegrityViolationException ex) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "Username already in use", ex);
        }
    }

    private static void checkPasswordLength(String password) {
        if (password.getBytes(StandardCharsets.UTF_8).length > 72) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST);
        }
    }

    private static String normalize(String username) {
        return username.toLowerCase(Locale.ROOT);
    }
}
