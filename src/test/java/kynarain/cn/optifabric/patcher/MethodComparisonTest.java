package kynarain.cn.optifabric.patcher;

import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

import org.junit.jupiter.api.Test;
import org.objectweb.asm.Opcodes;
import org.objectweb.asm.tree.InsnNode;
import org.objectweb.asm.tree.LabelNode;
import org.objectweb.asm.tree.LineNumberNode;
import org.objectweb.asm.tree.MethodNode;

/**
 * The comparison decides whether an OptiFine method really differs from the one it replaced, so the two things it must
 * get right are: line numbers and frames do not count as a difference, and a changed instruction does.
 */
class MethodComparisonTest {

	private static MethodNode method(String name, int constant) {
		MethodNode method = new MethodNode(Opcodes.ACC_PUBLIC, name, "()I", null, null);
		LabelNode start = new LabelNode();
		method.instructions.add(start);
		method.instructions.add(new LineNumberNode(1, start));
		method.instructions.add(new InsnNode(constant));
		method.instructions.add(new InsnNode(Opcodes.IRETURN));
		return method;
	}

	@Test
	void identicalMethodsAreEqual() {
		MethodComparison comparison = new MethodComparison(method("m", Opcodes.ICONST_1), method("m", Opcodes.ICONST_1));

		assertTrue(comparison.effectivelyEqual, "the same instructions have to compare equal");
		assertTrue(comparison.equal, "with no lambdas on either side, equal follows effectivelyEqual");
	}

	@Test
	void lineNumbersAreNotADifference() {
		MethodNode original = method("m", Opcodes.ICONST_1);
		MethodNode patched = method("m", Opcodes.ICONST_1);
		// A recompile moves the line numbers around; that is not a semantic change and must not make the method "different".
		((LineNumberNode) patched.instructions.get(1)).line = 42;

		MethodComparison comparison = new MethodComparison(original, patched);

		assertTrue(comparison.effectivelyEqual, "line numbers are skipped by the comparison");
		assertTrue(comparison.equal, "nothing else changed, so equal is still true");
	}

	@Test
	void changedInstructionsAreADifference() {
		MethodComparison comparison = new MethodComparison(method("m", Opcodes.ICONST_1), method("m", Opcodes.ICONST_2));

		assertFalse(comparison.effectivelyEqual, "a different constant is a real change");
		assertFalse(comparison.equal);
	}
}
