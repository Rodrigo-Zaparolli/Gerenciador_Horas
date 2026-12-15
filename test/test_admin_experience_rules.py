"""Administrative infrastructure security tests; isolated demo emulator only."""
import os
import uuid
import unittest
import requests
from datetime import datetime, timezone
from test.test_admin_rules import BASE, OWNER, fields, headers, patch, get
import test.test_admin_rules as legacy_rules


def write(path, data, timestamps=()):
    return {'update': {'name': BASE.split('/v1/')[1] + '/' + path,
                       'fields': fields(data)},
            'updateTransforms': [{'fieldPath': key, 'setToServerValue': 'REQUEST_TIME'}
                                 for key in timestamps]}


def commit(writes, uid):
    return requests.post(BASE + ':commit', json={'writes': writes},
                         headers=headers(uid), timeout=20)


def rating(uid, revision=1, history=None, overall=4):
    return {'uid': uid, 'scores': {key: overall for key in
            ['overall', 'ease', 'design', 'performance', 'features', 'stability', 'trust']},
            'comment': 'Test', 'version': 'test-v2', 'revision': revision,
            'historyId': history or uuid.uuid4().hex}


def rating_writes(data):
    path = 'system_ratings/' + data['uid']
    return [write(path, data, ['updatedAt']),
            write(path + '/history/' + data['historyId'], data, ['updatedAt'])]


@unittest.skipUnless(os.environ.get('ADMIN_RULES_EMULATOR') == '1',
                     'Requires isolated Firestore emulator')
class ExperienceRulesTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        legacy_rules.RulesTest.setUpClass()

    def setUp(self):
        self.uid = 'experience_' + uuid.uuid4().hex
        self.feedback = uuid.uuid4().hex

    def create_feedback(self):
        history = uuid.uuid4().hex
        data = {'uid': self.uid, 'category': 'bug', 'title': 'Example',
                'description': 'Example only', 'module': 'hours', 'version': 'test',
                'impact': '', 'status': 'received', 'priority': 'medium',
                'revision': 1, 'implementedVersion': '', 'historyId': history}
        path = 'system_feedbacks/' + self.feedback
        result = commit([write(path, data, ['createdAt', 'updatedAt']),
                         write(path + '/history/' + history, {**data, 'actor': self.uid},
                               ['createdAt', 'updatedAt'])], self.uid)
        self.assertEqual(result.status_code, 200, result.text)
        return path

    def test_rating_atomic_history_and_cross_account(self):
        data = rating(self.uid)
        self.assertEqual(commit(rating_writes(data)[:1], self.uid).status_code, 403)
        result = commit(rating_writes(data), self.uid)
        self.assertEqual(result.status_code, 200, result.text)
        self.assertEqual(get('system_ratings/' + self.uid, OWNER).status_code, 200)
        self.assertEqual(get('system_ratings/' + self.uid, 'stranger').status_code, 403)
        self.assertEqual(commit(rating_writes(rating(self.uid, 2)), 'stranger').status_code, 403)
        self.assertEqual(commit(rating_writes(data), self.uid).status_code, 403)
        self.assertEqual(commit(rating_writes(rating(self.uid, 2, overall=0)), self.uid).status_code, 403)
        result = commit(rating_writes(rating(self.uid, 2)), self.uid)
        self.assertEqual(result.status_code, 200, result.text)

    def test_feedback_private_and_status_isolation(self):
        path = self.create_feedback()
        self.assertEqual(get(path, self.uid).status_code, 200)
        self.assertEqual(get(path, 'stranger').status_code, 403)
        self.assertEqual(patch(path, {'status': 'implemented'}, self.uid).status_code, 403)
        private = path + '/private/management'
        result = commit([write(private, {'actor': OWNER, 'notes': 'Internal'}, ['updatedAt'])], OWNER)
        self.assertEqual(result.status_code, 200, result.text)
        self.assertEqual(get(private, self.uid).status_code, 403)
        self.assertEqual(get(private, OWNER).status_code, 200)
        self.assertEqual(get(path + '/history', self.uid).status_code, 403)

    def test_reply_immutable_and_visible_to_recipient(self):
        path = self.create_feedback() + '/messages/' + uuid.uuid4().hex
        item = write(path, {'actor': OWNER, 'body': 'Reply'}, ['createdAt'])
        self.assertEqual(commit([item], self.uid).status_code, 403)
        self.assertEqual(commit([item], OWNER).status_code, 200)
        self.assertEqual(get(path, self.uid).status_code, 200)
        self.assertEqual(get(path, 'stranger').status_code, 403)
        self.assertEqual(commit([item], OWNER).status_code, 403)

    def test_admin_update_requires_history_and_keeps_original_author(self):
        path = self.create_feedback()
        original = get(path, OWNER).json()['fields']
        history = uuid.uuid4().hex
        updated = {**original, **fields({'status': 'planned', 'priority': 'high',
                                        'revision': 2, 'historyId': history})}
        root = {'update': {'name': BASE.split('/v1/')[1] + '/' + path,
                           'fields': updated},
                'updateTransforms': [{'fieldPath': 'updatedAt',
                                      'setToServerValue': 'REQUEST_TIME'}]}
        audit = {'update': {'name': BASE.split('/v1/')[1] + '/' + path + '/history/' + history,
                            'fields': {**updated, **fields({'actor': OWNER})}},
                 'updateTransforms': [{'fieldPath': 'updatedAt',
                                       'setToServerValue': 'REQUEST_TIME'}]}
        self.assertEqual(commit([root], OWNER).status_code, 403)
        self.assertEqual(commit([root, audit], self.uid).status_code, 403)
        result = commit([root, audit], OWNER)
        self.assertEqual(result.status_code, 200, result.text)
        self.assertEqual(get(path, self.uid).json()['fields']['uid'], original['uid'])
        # Administrative updates cannot inject notes into the public document.
        root['update']['fields'].update(fields({'notes': 'must remain private'}))
        self.assertEqual(commit([root, audit], OWNER).status_code, 403)

    def test_feedback_notification_cannot_be_forged_or_redirected(self):
        path = 'experience_notifications/' + self.uid + '/items/' + uuid.uuid4().hex
        forged = write(path, {'kind': 'feedback_status', 'referenceId': 'missing',
                              'revision': 1, 'title': 'Forged', 'read': False}, ['createdAt'])
        self.assertEqual(commit([forged], self.uid).status_code, 403)
        path = self.create_feedback()
        self.assertEqual(get(path + '/private_history', self.uid).status_code, 403)

    def test_session_no_forged_time_cross_user_or_reopening(self):
        path = 'usage_profiles/' + self.uid + '/sessions/' + uuid.uuid4().hex
        initial = {'uid': self.uid, 'version': 'test', 'activeSeconds': 0,
                   'revision': 1, 'closed': False, 'source': 'app'}
        item = write(path, initial, ['startedAt', 'lastAt'])
        self.assertEqual(commit([item], 'stranger').status_code, 403)
        result = commit([item], self.uid)
        self.assertEqual(result.status_code, 200, result.text)
        self.assertEqual(get(path, 'stranger').status_code, 403)
        # Field masks preserve immutable session identity and start timestamp.
        def update(delta, revision, closed=False):
            w = write(path, {'activeSeconds': delta, 'revision': revision,
                            'closed': closed}, ['lastAt'])
            w['updateMask'] = {'fieldPaths': ['activeSeconds', 'revision', 'closed']}
            return commit([w], self.uid)
        self.assertEqual(update(120, 2).status_code, 403)
        self.assertEqual(update(0, 5).status_code, 403)
        result = update(0, 2, True)
        self.assertEqual(result.status_code, 200, result.text)
        self.assertEqual(update(0, 3).status_code, 403)

    def test_exclusive_lease_and_atomic_daily_totals(self):
        base = 'usage_profiles/' + self.uid
        first, second = uuid.uuid4().hex, uuid.uuid4().hex
        def session(id):
            return write(base + '/sessions/' + id, {
                'uid': self.uid, 'version': 'test', 'activeSeconds': 0,
                'revision': 1, 'closed': False, 'source': 'app'}, ['startedAt', 'lastAt'])
        self.assertEqual(commit([session(first), session(second)], self.uid).status_code, 200)
        def lease(id, revision, released=False):
            return write(base + '/monitor/active', {'sessionId': id,
                'revision': revision, 'released': released}, ['lastAt'])
        self.assertEqual(commit([lease(first, 1)], self.uid).status_code, 200)
        self.assertEqual(commit([lease(second, 2)], self.uid).status_code, 403)
        now = datetime.now(timezone.utc)
        day = datetime(now.year, now.month, now.day, tzinfo=timezone.utc)
        day_id = 'd' + str(int(day.timestamp() * 1000))
        daily = write(base + '/daily_usage/' + day_id, {
            'activeSeconds': 1, 'revision': 1, 'sessionId': first,
            'sessionRevision': 2}, ['updatedAt'])
        daily['update']['fields']['dayStart'] = {'timestampValue': day.isoformat()}
        pulse = write(base + '/sessions/' + first, {
            'activeSeconds': 1, 'revision': 2, 'closed': False}, ['lastAt'])
        pulse['updateMask'] = {'fieldPaths': ['activeSeconds', 'revision', 'closed']}
        self.assertEqual(commit([daily], self.uid).status_code, 403)
        self.assertEqual(commit([pulse, lease(first, 2)], self.uid).status_code, 403)
        result = commit([pulse, lease(first, 2), daily], self.uid)
        self.assertEqual(result.status_code, 200, result.text)
        self.assertEqual(get(base + '/daily_usage/' + day_id, 'stranger').status_code, 403)
        self.assertEqual(get(base + '/daily_usage/' + day_id, OWNER).status_code, 200)
        self.assertEqual(commit([lease(first, 3, True)], self.uid).status_code, 200)
        self.assertEqual(commit([lease(second, 4)], self.uid).status_code, 200)

    def test_expired_lease_can_be_recovered_without_replaying_old_time(self):
        base = 'usage_profiles/' + self.uid
        first, second = uuid.uuid4().hex, uuid.uuid4().hex
        for id in [first, second]:
            result = commit([write(base + '/sessions/' + id, {
                'uid': self.uid, 'version': 'test', 'activeSeconds': 0,
                'revision': 1, 'closed': False, 'source': 'app'}, ['startedAt', 'lastAt'])], self.uid)
            self.assertEqual(result.status_code, 200, result.text)
        seed = {'fields': fields({'sessionId': first, 'revision': 1, 'released': False})}
        seed['fields']['lastAt'] = {'timestampValue': '2020-01-01T00:00:00Z'}
        requests.patch(BASE + '/' + base + '/monitor/active', json=seed,
                       headers=headers('__seed__'), timeout=10).raise_for_status()
        result = commit([write(base + '/monitor/active', {
            'sessionId': second, 'revision': 2, 'released': False}, ['lastAt'])], self.uid)
        self.assertEqual(result.status_code, 200, result.text)
        self.assertEqual(get(base + '/sessions/' + second, self.uid).json()
                         ['fields']['activeSeconds']['integerValue'], '0')

    def test_notification_submission_reference_and_acknowledgement(self):
        data = rating(self.uid)
        path = 'experience_notifications/' + OWNER + '/items/' + data['historyId']
        notice = write(path, {'kind': 'rating', 'referenceId': self.uid,
                       'revision': 1, 'title': 'New rating', 'read': False}, ['createdAt'])
        self.assertEqual(commit([notice], self.uid).status_code, 403)
        result = commit([*rating_writes(data), notice], self.uid)
        self.assertEqual(result.status_code, 200, result.text)
        self.assertEqual(get(path, self.uid).status_code, 403)
        self.assertEqual(get(path, OWNER).status_code, 200)
        self.assertEqual(patch(path + '?updateMask.fieldPaths=read', {'read': True}, OWNER).status_code, 200)


if __name__ == '__main__':
    unittest.main(verbosity=2)
