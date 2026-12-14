package com.peach.asterloom.server;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Profile;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;
import org.springframework.web.servlet.HandlerInterceptor;
import org.springframework.web.servlet.config.annotation.InterceptorRegistry;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.time.Instant;
import java.util.ArrayDeque;

@RestController
@Profile("postgres & personal")
public class PersonalAccess implements WebMvcConfigurer {
    public record Credentials(String password) {}
    private final byte[] secret;
    private final ArrayDeque<Instant> failures = new ArrayDeque<>();

    public PersonalAccess(@Value("${ADMIN_PASSWORD}") String password) {
        if (password.strip().length() < 16 || password.length() > 256)
            throw new IllegalArgumentException("Admin password must contain 16 to 256 characters");
        secret = password.getBytes(StandardCharsets.UTF_8);
    }

    @Override
    public void addInterceptors(InterceptorRegistry registry) {
        registry.addInterceptor(new HandlerInterceptor() {
            @Override
            public boolean preHandle(HttpServletRequest request, HttpServletResponse response, Object handler) {
                response.setHeader("Cache-Control", "no-store");
                response.setHeader("X-Content-Type-Options", "nosniff");
                response.setHeader("X-Frame-Options", "DENY");
                if (!"1".equals(request.getHeader("X-Asterloom"))) {
                    response.setStatus(403);
                    return false;
                }
                if ("POST".equals(request.getMethod()) && !"/api/logout".equals(request.getRequestURI())) {
                    int limit = "/api/login".equals(request.getRequestURI()) ? 4096 : 1024 * 1024;
                    if (request.getContentLengthLong() < 0 || request.getContentLengthLong() > limit) {
                        response.setStatus(413);
                        return false;
                    }
                }
                if ("/api/login".equals(request.getRequestURI()) && "POST".equals(request.getMethod())) return true;
                var session = request.getSession(false);
                if (session == null || !Boolean.TRUE.equals(session.getAttribute("owner"))) {
                    response.setStatus(401);
                    return false;
                }
                return true;
            }
        }).addPathPatterns("/api/**");
    }

    /** 单机单账号，失败次数全局限制，不信任代理转发的地址。 */
    @PostMapping("/api/login")
    public synchronized void login(@RequestBody Credentials input, HttpServletRequest request) {
        Instant now = Instant.now();
        while (!failures.isEmpty() && failures.peek().isBefore(now.minusSeconds(60))) failures.remove();
        if (failures.size() >= 8) throw new ResponseStatusException(HttpStatus.TOO_MANY_REQUESTS);
        if (input.password() == null || !MessageDigest.isEqual(secret, input.password().getBytes(StandardCharsets.UTF_8))) {
            failures.add(now);
            throw new ResponseStatusException(HttpStatus.UNAUTHORIZED);
        }
        failures.clear();
        var old = request.getSession(false);
        if (old != null) old.invalidate();
        request.getSession(true).setAttribute("owner", true);
    }

    @PostMapping("/api/logout")
    public void logout(HttpServletRequest request) {
        request.getSession(false).invalidate();
    }
}
