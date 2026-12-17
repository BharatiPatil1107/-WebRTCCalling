from odoo import http, fields
from odoo.http import request
import json

class WebRTCController(http.Controller):

    @http.route('/webrtc/login', type='json', auth='none', methods=['POST'], csrf=False)
    def webrtc_login(self):
        params = request.get_json_data()
        db = params.get('db')
        user = params.get('username')
        password = params.get('password')
        
        try:
            uid = request.session.authenticate(db, user, password)
            if uid:
                user_info = request.env['res.users'].sudo().browse(uid)
                return {
                    'success': True,
                    'user_id': uid,
                    'name': user_info.name,
                    'session_id': request.session.sid
                }
        except Exception as e:
            return {'success': False, 'message': str(e)}
        return {'success': False, 'message': 'Invalid credentials'}

    @http.route('/webrtc/users', type='json', auth='user', methods=['POST'])
    def get_users(self):
        current_uid = request.uid
        users = request.env['res.users'].sudo().search([('id', '!=', current_uid), ('share', '=', False)])
        user_list = []
        for user in users:
            user_list.append({
                'id': user.id,
                'name': user.name,
                'email': user.email,
                'image_url': f'/web/image/res.users/{user.id}/image_128'
            })
        return {'success': True, 'users': user_list}

    @http.route('/webrtc/call/save', type='json', auth='user', methods=['POST'])
    def save_call_log(self):
        params = request.get_json_data()
        log_data = {
            'caller_id': params.get('caller_id'),
            'receiver_id': params.get('receiver_id'),
            'call_type': params.get('call_type'),
            'duration': params.get('duration'),
            'status': params.get('status'),
            'start_time': params.get('start_time') or fields.Datetime.now()
        }
        log = request.env['webrtc.call.log'].sudo().create(log_data)
        return {'success': True, 'log_id': log.id}

    @http.route('/webrtc/call/history', type='json', auth='user', methods=['POST'])
    def get_call_history(self):
        current_uid = request.uid
        logs = request.env['webrtc.call.log'].sudo().search([
            '|', ('caller_id', '=', current_uid), ('receiver_id', '=', current_uid)
        ], order='start_time desc', limit=50)
        
        history = []
        for log in logs:
            is_caller = log.caller_id.id == current_uid
            other_user = log.receiver_id if is_caller else log.caller_id
            history.append({
                'id': log.id,
                'other_user_name': other_user.name,
                'type': log.call_type,
                'duration': log.duration,
                'status': log.status,
                'is_outgoing': is_caller,
                'time': log.start_time
            })
        return {'success': True, 'history': history}
