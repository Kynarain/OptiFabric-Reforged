/*
 * New in the 26.x port: the 2.1.0 title-screen dialog was a vanilla ConfirmScreen with two buttons that only
 * copied text to the clipboard, so the only way out of it was Escape. This is the same information with a
 * third, explicit way back to the main menu, and a title that says what kind of message it is - a capability
 * notice (this OptiFine build cannot load shaders) is not an error and is not painted red any more.
 */
package kynarain.cn.optifabric.gui;

import java.util.List;

import net.minecraft.client.gui.GuiGraphicsExtractor;
import net.minecraft.client.gui.components.Button;
import net.minecraft.client.gui.screens.Screen;
import net.minecraft.client.gui.screens.TitleScreen;
import net.minecraft.network.chat.Component;
import net.minecraft.util.FormattedCharSequence;

/**
 * A small three-button message screen: continue to the main menu, and the two clipboard shortcuts the 2.1.0
 * dialog had. It replaces the title screen, so it draws its own dimmed background.
 *
 * <p>The layout is computed from the bottom up, because the buttons are the part that must never overlap the
 * text: the text block is anchored to the row above "Continue to main menu".
 */
public class OptifabricNoticeScreen extends Screen {
	/** Colours are ARGB here: a bare 0xRRGGBB is fully transparent in this pipeline. */
	private static final int BODY_COLOUR = 0xFFE0E0E0;
	private static final int BACKDROP = 0xC0101010;

	private static final int CONTINUE_WIDTH = 200;
	private static final int COPY_WIDTH = 150;
	private static final int GAP = 8;
	private static final int LINE_HEIGHT = 10;

	private final Component heading;
	private final Component body;
	private final int headingColour;
	private final String leftLabel;
	private final Runnable leftAction;
	private final String rightLabel;
	private final Runnable rightAction;

	/**
	 * @param heading       the title line: neutral for a notice, red for an error
	 * @param body          the explanation, wrapped to the screen width
	 * @param headingColour ARGB colour for the heading line
	 * @param leftLabel     left clipboard shortcut label
	 * @param leftAction    fills the clipboard for the left button
	 * @param rightLabel    right clipboard shortcut label
	 * @param rightAction   fills the clipboard for the right button
	 */
	public OptifabricNoticeScreen(Component heading, Component body, int headingColour,
			String leftLabel, Runnable leftAction, String rightLabel, Runnable rightAction) {
		super(heading);
		this.heading = heading;
		this.body = body;
		this.headingColour = headingColour;
		this.leftLabel = leftLabel;
		this.leftAction = leftAction;
		this.rightLabel = rightLabel;
		this.rightAction = rightAction;
	}

	private int continueY() {
		return this.height - 62;
	}

	private int copyY() {
		return this.height - 34;
	}

	@Override
	protected void init() {
		int centre = this.width / 2;

		addRenderableWidget(Button.builder(Component.literal("Continue to main menu"), button -> continueToTitleScreen())
				.bounds(centre - CONTINUE_WIDTH / 2, continueY(), CONTINUE_WIDTH, 20).build());
		addRenderableWidget(Button.builder(Component.literal(leftLabel), button -> leftAction.run())
				.bounds(centre - COPY_WIDTH - GAP / 2, copyY(), COPY_WIDTH, 20).build());
		addRenderableWidget(Button.builder(Component.literal(rightLabel), button -> rightAction.run())
				.bounds(centre + GAP / 2, copyY(), COPY_WIDTH, 20).build());
	}

	/** The third button, and the point of this class: leave the message without pressing Escape. */
	private void continueToTitleScreen() {
		if (this.minecraft != null) {
			this.minecraft.setScreenAndShow(new TitleScreen());
		}
	}

	@Override
	public void extractRenderState(GuiGraphicsExtractor context, int mouseX, int mouseY, float delta) {
		context.fill(0, 0, this.width, this.height, BACKDROP);

		List<FormattedCharSequence> lines = this.font.split(this.body, this.width - 60);

		//Bottom-up: the text block ends 12px above the Continue button, and never starts above y=12.
		int blockHeight = 14 + lines.size() * LINE_HEIGHT;
		int top = Math.max(12, continueY() - 12 - blockHeight);

		String headingText = this.heading.getString();
		int headingWidth = this.font.width(headingText);
		context.text(this.font, headingText, (this.width - headingWidth) / 2, top, this.headingColour);

		int y = top + 14;
		for (FormattedCharSequence line : lines) {
			int lineWidth = this.font.width(line);
			context.text(this.font, line, (this.width - lineWidth) / 2, y, BODY_COLOUR);
			y += LINE_HEIGHT;
		}

		super.extractRenderState(context, mouseX, mouseY, delta);
	}

	@Override
	public boolean isPauseScreen() {
		return false;
	}
}
