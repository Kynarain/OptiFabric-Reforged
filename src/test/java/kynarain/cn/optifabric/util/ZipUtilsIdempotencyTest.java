package kynarain.cn.optifabric.util;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.io.File;
import java.io.IOException;
import java.io.OutputStream;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.security.MessageDigest;
import java.util.zip.ZipEntry;
import java.util.zip.ZipOutputStream;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.io.TempDir;

/**
 * The jar pipeline rewrites a jar in place and is expected to be safe to run on a jar that was already rewritten: the
 * patched-class cache can be rebuilt on top of an existing file, and a second pass must not change the bytes. A
 * transformer that keeps every entry is the simplest way to state that rule, because it only exercises the copy path.
 */
class ZipUtilsIdempotencyTest {

	private static File makeZip(Path directory, String... entries) throws IOException {
		File zip = directory.resolve("input.zip").toFile();
		try (ZipOutputStream out = new ZipOutputStream(Files.newOutputStream(zip.toPath()))) {
			for (String entry : entries) {
				out.putNextEntry(new ZipEntry(entry));
				out.write(("contents of " + entry).getBytes(StandardCharsets.UTF_8));
				out.closeEntry();
			}
		}
		return zip;
	}

	private static String sha256(File file) throws Exception {
		MessageDigest digest = MessageDigest.getInstance("SHA-256");
		return java.util.HexFormat.of().formatHex(digest.digest(Files.readAllBytes(file.toPath())));
	}

	@Test
	void keepingEveryEntryTwiceLeavesTheJarByteIdentical(@TempDir Path directory) throws Exception {
		File zip = makeZip(directory, "a.txt", "dir/b.class", "dir/c.class");

		ZipUtils.filterInPlace(zip, (file, entry) -> true);
		String afterFirst = sha256(zip);

		ZipUtils.filterInPlace(zip, (file, entry) -> true);
		String afterSecond = sha256(zip);

		assertEquals(afterFirst, afterSecond, "a second no-op rewrite must be byte-identical");
		assertTrue(ZipUtils.isValid(zip), "the rewritten file is still a readable zip");
		assertEquals(3, countEntries(zip), "no entry is lost by a pass that keeps everything");
	}

	private static int countEntries(File zip) throws IOException {
		int count = 0;
		try (java.util.zip.ZipFile file = new java.util.zip.ZipFile(zip)) {
			for (var ignored : java.util.Collections.list(file.entries())) {
				count++;
			}
		}
		return count;
	}
}
