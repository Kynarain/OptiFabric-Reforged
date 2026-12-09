/*
 * Ported from OptiFabric (https://github.com/Chocohead/OptiFabric), MPL-2.0.
 * Adapted for Minecraft 1.20.6 and 1.21.11 / Fabric Loader 0.19.x.
 */
package kynarain.cn.optifabric.mod;

import java.io.PrintWriter;
import java.io.StringWriter;

public class OptifabricError {
	private static String error;
	private static String stack;
	private static boolean notice;
	private static String noticeHeading;

	public static boolean hasError() {
		return error != null;
	}

	/** Whether the message on screen is a capability notice rather than a failure; only a notice is not red. */
	public static boolean isNotice() {
		return notice;
	}

	public static String getError() {
		return error;
	}

	public static void setError(String error) {
		OptifabricError.error = error;
		notice = false;
	}

	public static void setError(Throwable t, String error) {
		OptifabricError.error = error;
		notice = false;
		logError(t);
	}

	public static void setError(String error, Object... args) {
		OptifabricError.error = String.format(error, args);
		notice = false;
	}

	/**
	 * A message that is not a failure: the mod started and works, but the OptiFine build in use cannot do
	 * something. The title screen renders it with a neutral heading and no trace behind it.
	 */
	/** The heading a notice is shown with; null means the default one for the notice kinds that set none. */
	public static String getNoticeHeading() {
		return noticeHeading;
	}

	public static void setNoticeHeading(String heading) {
		noticeHeading = heading;
	}

	public static void setNotice(String error, Object... args) {
		OptifabricError.error = String.format(error, args);
		notice = true;
	}

	public static void logError(Throwable t) {
		StringWriter error = new StringWriter();
		t.printStackTrace(new PrintWriter(error));
		stack = error.toString();
	}

	public static String getErrorLog() {
		return stack;
	}
}
