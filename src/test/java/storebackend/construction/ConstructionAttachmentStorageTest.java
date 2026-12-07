package storebackend.construction;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

import java.io.ByteArrayInputStream;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;
import storebackend.service.MinioService;

class ConstructionAttachmentStorageTest {
 @Test void newAttachmentUsesTheExistingPrivateBucket() {
  var minio = mock(MinioService.class);
  var storage = new ConstructionAttachmentStorage(minio);
  byte[] image = {1, 2, 3};

  String key = storage.upload(image, "image/jpeg");

  assertTrue(key.startsWith("hisabdar/attachments/"));
  verify(minio).uploadToPrivateBucket(any(ByteArrayInputStream.class), eq(3L), eq("image/jpeg"), eq(key));
 }

 @Test void oldDatabaseAttachmentMovesToPrivateBucketWhenOpened() {
  var minio = mock(MinioService.class);
  var storage = new ConstructionAttachmentStorage(minio);
  var file = new ConstructionAttachment();
  file.setMediaType("application/pdf");
  file.setContent(new byte[]{1, 2, 3});

  assertArrayEquals(new byte[]{1, 2, 3}, storage.read(file));
  assertNotNull(file.getObjectKey());
  assertEquals(0, file.getContent().length);
  verify(minio).uploadToPrivateBucket(any(ByteArrayInputStream.class), eq(3L), eq("application/pdf"), eq(file.getObjectKey()));
  when(minio.getFileFromPrivateBucket(file.getObjectKey())).thenReturn(new ByteArrayInputStream(new byte[]{1, 2, 3}));
  assertArrayEquals(new byte[]{1, 2, 3}, storage.read(file));
 }

 @Test void unavailablePrivateBucketFailsWithoutSavingAnAttachment() {
  var minio = mock(MinioService.class);
  doThrow(new RuntimeException("not configured")).when(minio)
      .uploadToPrivateBucket(any(), anyLong(), anyString(), anyString());
  var storage = new ConstructionAttachmentStorage(minio);

  var error = assertThrows(ResponseStatusException.class,
      () -> storage.upload(new byte[]{1}, "image/jpeg"));
  assertEquals(HttpStatus.SERVICE_UNAVAILABLE, error.getStatusCode());
 }
}
