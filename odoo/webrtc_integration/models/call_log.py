from odoo import models, fields

class CallLog(models.Model):
    _name = 'webrtc.call.log'
    _description = 'WebRTC Call Logs'

    caller_id = fields.Many2one('res.users', string='Caller', required=True)
    receiver_id = fields.Many2one('res.users', string='Receiver', required=True)
    call_type = fields.Selection([
        ('audio', 'Audio Call'),
        ('video', 'Video Call')
    ], string='Call Type', default='audio')
    duration = fields.Integer(string='Duration (seconds)', default=0)
    status = fields.Selection([
        ('completed', 'Completed'),
        ('missed', 'Missed'),
        ('rejected', 'Rejected')
    ], string='Status', default='missed')
    start_time = fields.Datetime(string='Start Time', default=fields.Datetime.now)
