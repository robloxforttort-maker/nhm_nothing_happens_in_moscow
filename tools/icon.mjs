// При экспорте из Linux меняем только группу значков Windows, без Wine.
import fs from 'node:fs';
import { NtExecutable, NtExecutableResource } from 'pe-library';
import { Data, Resource } from 'resedit';
const file = process.argv[2];
const exe = NtExecutable.from(fs.readFileSync(file));
const resources = NtExecutableResource.from(exe);
const icons = Data.IconFile.from(fs.readFileSync('ui/nhm.ico')).icons.map(i => i.data);
const groups = Resource.IconGroupEntry.fromEntries(resources.entries);
if (!groups.length || icons.length !== 6) throw Error('Missing icon resources');
for (const group of groups)
    Resource.IconGroupEntry.replaceIconsForResource(resources.entries, group.id, group.lang, icons);
resources.outputResource(exe);
fs.writeFileSync(file, Buffer.from(exe.generate()));
