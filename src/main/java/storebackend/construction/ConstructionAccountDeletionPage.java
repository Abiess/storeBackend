package storebackend.construction;

import org.springframework.core.io.ClassPathResource;
import org.springframework.core.io.Resource;
import org.springframework.http.CacheControl;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

import java.nio.charset.StandardCharsets;

@RestController
public class ConstructionAccountDeletionPage {
    @GetMapping("/api/public/hisabdar/delete-account")
    public ResponseEntity<Resource> deletionPage() {
        return ResponseEntity.ok()
                .cacheControl(CacheControl.noStore())
                .contentType(new MediaType("text", "html", StandardCharsets.UTF_8))
                .header("X-Content-Type-Options", "nosniff")
                .body(new ClassPathResource("hisabdar/delete-account.html"));
    }

    @GetMapping("/api/public/hisabdar/privacy")
    public ResponseEntity<Resource> privacyPage() {
        return ResponseEntity.ok()
                .cacheControl(CacheControl.noStore())
                .contentType(new MediaType("text", "html", StandardCharsets.UTF_8))
                .header("X-Content-Type-Options", "nosniff")
                .body(new ClassPathResource("hisabdar/privacy.html"));
    }
}
