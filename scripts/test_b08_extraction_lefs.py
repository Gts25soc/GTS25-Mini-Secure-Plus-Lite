#!/usr/bin/env python3
import tempfile
import unittest
from pathlib import Path

from b08_make_extraction_lefs import strip_obs


SAMPLE = """VERSION 5.8 ;
MACRO cell_a
  PIN A
    PORT
      LAYER Metal1 ;
      RECT 0 0 1 1 ;
    END
  END A
  OBS
    LAYER Metal1 ;
    RECT 0 0 2 2 ;
  END
END cell_a
MACRO cell_b
  PIN B
    PORT
      LAYER TopMetal1 ;
      RECT 0 0 1 1 ;
    END
  END B
END cell_b
END LIBRARY
"""


class ExtractionLefTests(unittest.TestCase):
    def test_strip_obs_preserves_macro_and_pin_counts(self):
        with tempfile.TemporaryDirectory() as td:
            src = Path(td) / "in.lef"
            dst = Path(td) / "out.lef"
            src.write_text(SAMPLE)
            record = strip_obs(src, dst)
            self.assertEqual(record["obs_blocks_removed"], 1)
            self.assertEqual(record["before"]["macros"], record["after"]["macros"])
            self.assertEqual(record["before"]["pins"], record["after"]["pins"])
            self.assertNotIn("\n  OBS\n", dst.read_text())

    def test_no_obs_source_is_rejected(self):
        with tempfile.TemporaryDirectory() as td:
            src = Path(td) / "in.lef"
            dst = Path(td) / "out.lef"
            src.write_text(SAMPLE.replace("  OBS\n    LAYER Metal1 ;\n    RECT 0 0 2 2 ;\n  END\n", ""))
            with self.assertRaises(ValueError):
                strip_obs(src, dst)

    def test_unterminated_obs_is_rejected(self):
        with tempfile.TemporaryDirectory() as td:
            src = Path(td) / "in.lef"
            dst = Path(td) / "out.lef"
            src.write_text("MACRO bad\n  OBS\n    LAYER Metal1 ;\n")
            with self.assertRaises(ValueError):
                strip_obs(src, dst)


if __name__ == "__main__":
    unittest.main()
