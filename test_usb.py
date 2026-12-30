import unittest
from unittest.mock import patch
from pathlib import Path
import json
import tempfile
import homelayout as h


class USB(unittest.TestCase):
    def test_conversion(self):
        a = lambda n: {'bundleIdentifier': 'com.' + n}
        self.assertEqual(h.convert([[a('dock')], [{'displayName':'Music','iconLists':[[a('a')],[a('b')]]}]]),
                         [['com.dock'], [['Music',['com.a'],['com.b']]]])

    def test_reject(self):
        for data in [[[], []], [[], ['a.b','a.b']], [[], [['Empty']]], [[], ['a.b', None]]]:
            with self.assertRaises(ValueError):
                h.validate(data)

    def test_apply(self):
        before = [[], ['a.b', 'a.c']]
        after = [[], ['a.c', 'a.b']]
        with tempfile.TemporaryDirectory() as root, patch('subprocess.check_output',return_value='ECID: 0x12'), patch('subprocess.run') as run, patch.object(h,'capture',return_value=before), patch.object(h,'read',return_value=after), patch('builtins.input',side_effect=['NO','APPLY']):
            path = Path(root)/'file.json'
            path.write_text(json.dumps([[],['a.b']]))
            with self.assertRaises(ValueError):
                h.apply(path)
            path.write_text(json.dumps(after))
            with self.assertRaises(ValueError):
                h.apply(path)
            run.assert_not_called()
            h.apply(path)
            self.assertEqual(run.call_args.args[0][1:4], ['-e','0x12','set-icon-layout'])
