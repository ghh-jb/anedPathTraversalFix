#include <Foundation/Foundation.h>

NSError *_aned_traversal_error(void) {
	return [NSError errorWithDomain:@"com.apple.aned" code:-1 userInfo:@{NSLocalizedDescriptionKey:@"path traversal rejected"}];
}
void _aned_reply_error(id reply) {
	if (!reply)
		return;
	void (^blk)(BOOL, NSDictionary *, NSError *) = reply;
	blk(NO, @{}, _aned_traversal_error());
}

BOOL _aned_isTraversal(NSString *csIdentity, NSString *inMemTypeKey) {
	NSLog(@"[aned_path_traversal_fix] inMemTypeKey=%@", inMemTypeKey);
	if (inMemTypeKey == nil)
		return NO;
	if ([csIdentity containsString:@"../"])
		return YES;
	if ([inMemTypeKey containsString:@".."])
		return YES;
	return NO;
}

NSString* in_mem(id options) {
	return options[@"kANEFIsInMemoryModelTypeKey"];
}


%hook _ANEServer

- (void)doCompileModel:(id)model csIdentity:(id)csIdentity sandboxExtension:(id)sandboxExtension options:(id)options qos:(unsigned int)qos withReply:(id)reply {
	if (_aned_isTraversal(csIdentity, in_mem(options))) {
		_aned_reply_error(reply);
		return;
	}
	%orig;
}

- (id)compileAsNeededAndLoadCachedModel:(id)model csIdentity:(id)csIdentity sandboxExtension:(id)sandboxExtension options:(id)options qos:(unsigned int)qos modelAttributes:(id *)modelAttributes error:(id *)error {
	if (_aned_isTraversal(csIdentity, in_mem(options))) {
		*error = _aned_traversal_error();
		return nil;
	}
	return %orig;
}

- (void)loadModel:(id)model sandboxExtension:(id)sandboxExtension options:(id)options qos:(unsigned int)qos withReply:(id)reply {
	if (_aned_isTraversal(nil, in_mem(options))) {
		_aned_reply_error(reply);
		return;
	}
	%orig;
}

%end
