package storebackend.construction;

import org.junit.jupiter.api.Test;
import org.springframework.http.HttpStatus;

import java.nio.charset.StandardCharsets;

import static org.junit.jupiter.api.Assertions.*;

class ConstructionAccountDeletionPageTest {
    @Test
    void publicDeletionResourceOffersARequestWithoutAnAppLogin() throws Exception {
        var response = new ConstructionAccountDeletionPage().deletionPage();
        assertEquals(HttpStatus.OK, response.getStatusCode());
        assertEquals("text/html", response.getHeaders().getContentType().getType() + "/"
                + response.getHeaders().getContentType().getSubtype());
        var html = new String(response.getBody().getInputStream().readAllBytes(), StandardCharsets.UTF_8);
        assertTrue(html.contains("Al-Konnache"));
        assertTrue(html.contains("mailto:essoudati@gmail.com"));
        assertTrue(html.contains("lang=\"fr\""));
        assertTrue(html.contains("lang=\"ar\""));
    }
}
