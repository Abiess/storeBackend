package storebackend.verification;

import java.net.URI;
import java.time.Clock;
import java.time.Duration;
import java.util.Arrays;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.client.SimpleClientHttpRequestFactory;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;
import org.springframework.web.server.ResponseStatusException;

@RestController
@RequestMapping("/api/public/bau/whatsapp-verification")
@ConditionalOnProperty(name = "bau.whatsapp-verification.enabled", havingValue = "true")
public class WhatsAppVerificationController {
    private final VerificationCodes codes = new VerificationCodes(Clock.systemUTC());
    private final RestClient client;
    private final URI endpoint;
    private final String template;
    private final List<String> recipients;

    WhatsAppVerificationController(
            @Value("${bau.whatsapp-verification.sender-id:}") String sender,
            @Value("${bau.whatsapp-verification.token:}") String token,
            @Value("${bau.whatsapp-verification.template:}") String template,
            @Value("${bau.whatsapp-verification.test-recipients:}") String recipients,
            @Value("${whatsapp.api-version:v22.0}") String version) {
        if (!sender.matches("[0-9]+") || token.isBlank() || !template.matches("[a-z0-9_]+") ||
                !version.matches("v[0-9]+\\.[0-9]+") || recipients.isBlank())
            throw new IllegalStateException("Incomplete Bau WhatsApp pilot configuration");
        this.template = template;
        this.recipients = Arrays.stream(recipients.split(",")).map(String::trim)
                .map(VerificationCodes::normalizeMoroccan).toList();
        endpoint = URI.create("https://graph.facebook.com/" + version + "/" + sender + "/messages");
        var factory = new SimpleClientHttpRequestFactory();
        factory.setConnectTimeout(Duration.ofSeconds(5));
        factory.setReadTimeout(Duration.ofSeconds(8));
        client = RestClient.builder().requestFactory(factory)
                .defaultHeaders(h -> h.setBearerAuth(token)).build();
    }

    public record Send(String phone, String language) {}
    public record Check(UUID challenge, String code) {}
    public record Issued(UUID challenge) {}

    @PostMapping("/send")
    public Issued send(@RequestBody Send request) {
        String phone;
        try { phone = VerificationCodes.normalizeMoroccan(request.phone()); }
        catch (IllegalArgumentException ex) { throw new ResponseStatusException(HttpStatus.BAD_REQUEST); }
        if (!recipients.contains(phone)) throw new ResponseStatusException(HttpStatus.FORBIDDEN);
        var language = "ar".equals(request.language()) ? "ar" : "fr";
        VerificationCodes.Challenge challenge;
        try { challenge = codes.issue(phone); }
        catch (IllegalStateException ex) { throw new ResponseStatusException(HttpStatus.TOO_MANY_REQUESTS); }
        var param = Map.of("type", "text", "text", challenge.code());
        var payload = Map.of("messaging_product", "whatsapp", "to", phone.substring(1),
                "type", "template", "template", Map.of(
                "name", template, "language", Map.of("code", language), "components", List.of(
                    Map.of("type", "body", "parameters", List.of(param)),
                    Map.of("type", "button", "sub_type", "url", "index", "0", "parameters", List.of(param)))));
        try {
            var response = client.post().uri(endpoint).contentType(MediaType.APPLICATION_JSON)
                    .body(payload).retrieve().body(com.fasterxml.jackson.databind.JsonNode.class);
            if (response == null || !response.path("messages").isArray() ||
                    response.path("messages").isEmpty())
                throw new ResponseStatusException(HttpStatus.BAD_GATEWAY);
        } catch (RestClientException | ResponseStatusException ex) {
            codes.invalidate(challenge.id());
            throw new ResponseStatusException(HttpStatus.BAD_GATEWAY);
        }
        return new Issued(challenge.id());
    }

    @PostMapping("/check")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void check(@RequestBody Check request) {
        if (request.challenge() == null || !codes.consume(request.challenge(), request.code()))
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST);
    }
}
