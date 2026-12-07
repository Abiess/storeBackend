package storebackend.construction;

import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpStatus;
import org.springframework.mock.web.MockHttpServletRequest;
import org.springframework.mock.web.MockHttpServletResponse;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.test.util.ReflectionTestUtils;
import org.springframework.web.server.ResponseStatusException;
import storebackend.entity.User;
import storebackend.repository.UserRepository;
import storebackend.security.JwtAuthenticationFilter;
import storebackend.security.JwtUtil;
import storebackend.service.RateLimitService;

import java.util.Optional;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

class ConstructionSessionTest {
    private final JwtUtil jwt = new JwtUtil();
    private final ConstructionAccountRepository accounts = mock(ConstructionAccountRepository.class);
    private final UserRepository users = mock(UserRepository.class);
    private final BCryptPasswordEncoder passwords = new BCryptPasswordEncoder(4);
    private final ConstructionSessionController controller =
            new ConstructionSessionController(accounts, users, passwords, jwt, new RateLimitService());

    @AfterEach
    void clearAuthentication() {
        SecurityContextHolder.clearContext();
    }

    @Test
    void usernameLoginIssuesTokenLimitedToConstructionRoutes() throws Exception {
        ReflectionTestUtils.setField(jwt, "secret", "a-test-key-with-at-least-thirty-two-bytes");
        var account = new ConstructionAccount();
        var owner = new User();
        account.setOwner(owner);
        account.setPasswordHash(passwords.encode("test-password"));
        when(accounts.findByUsername("foreman")).thenReturn(Optional.of(account));

        var token = controller.login(new ConstructionSessionController.Login("Foreman", "test-password"),
                request("/api/construction/login")).token();
        assertNull(jwt.extractUserId(token));
        var filter = new JwtAuthenticationFilter(jwt, users, new ObjectMapper(), accounts);
        var construction = request("/api/construction/projects/42/contracts");
        construction.addHeader("Authorization", "Bearer " + token);
        filter.doFilter(construction, new MockHttpServletResponse(), (req, res) -> {
            var auth = SecurityContextHolder.getContext().getAuthentication();
            assertSame(owner, auth.getPrincipal());
            assertEquals("ROLE_HISABDAR", auth.getAuthorities().iterator().next().getAuthority());
        });

        SecurityContextHolder.clearContext();
        for (String path : new String[]{"/api/construction/accounts", "/api/stores/42/admin", "/api/auth/me"}) {
            var other = request(path);
            other.addHeader("Authorization", "Bearer " + token);
            filter.doFilter(other, new MockHttpServletResponse(),
                    (req, res) -> assertNull(SecurityContextHolder.getContext().getAuthentication()));
        }
        verifyNoInteractions(users);
    }

    @Test
    void loginRejectsUnknownNamesAndProvisioningRejectsDuplicates() {
        when(accounts.existsByUsername("foreman")).thenReturn(true);

        assertEquals(HttpStatus.UNAUTHORIZED, assertThrows(ResponseStatusException.class,
                () -> controller.login(new ConstructionSessionController.Login("Foreman", "test-password"),
                        request("/api/construction/login"))).getStatusCode());

        assertEquals(HttpStatus.CONFLICT, assertThrows(ResponseStatusException.class,
                () -> controller.createAccount(new ConstructionSessionController.NewAccount(
                        "Foreman", "test-password"))).getStatusCode());
        verifyNoInteractions(users);
    }

    private MockHttpServletRequest request(String path) {
        return new MockHttpServletRequest("GET", path);
    }
}
