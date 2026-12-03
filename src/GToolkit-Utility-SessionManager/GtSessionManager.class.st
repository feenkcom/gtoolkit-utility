"
I am GtSessionMananger.
I am a SessionManager.

I use my own session class, GtWorkingSession, that records GtSessionHandlerEvent object in me during startUp and shutDown.

This record of events documents what happened and how long each step took.
"
Class {
	#name : #GtSessionManager,
	#superclass : #SessionManager,
	#instVars : [
		'startUpEvents',
		'shutDownEvents'
	],
	#category : #'GToolkit-Utility-SessionManager-Base'
}

{ #category : #'system changes' }
GtSessionManager class >> classRemoved: anAnnouncement [
	"The removed class is already obsolete when it is announced (its name is AnObsoleteFoo): unregister its original name"

	self default unregisterClassNamed: anAnnouncement classRemoved originalName
]

{ #category : #utilities }
GtSessionManager class >> install [
	"Install an instance of me as a replacement for the normal SessionManager"
	
	| newSessionManager currentSession|
	newSessionManager := self new.
	SessionManager default gtStartupListWithDetails do: [ :each |
		"make sure to use the category of the new manager"
		newSessionManager 
			register: each third 
			inCategory: (newSessionManager categoryNamed: each first name) 
			atPriority: each second ].
	"change the class of the current session while keeping its identity"
	currentSession := SessionManager default currentSession.
	GtWorkingSession adoptInstance: currentSession.
	newSessionManager installSession: currentSession.
	currentSession manager: newSessionManager.
	SessionManager default: newSessionManager.
	self subscribeToClassChanges.
	^ newSessionManager
]

{ #category : #utilities }
GtSessionManager class >> subscribeToClassChanges [
	"Unregister the handlers of removed classes and follow renamed ones: in a Pharo 13 image the session manager
	is not subscribed to these announcements (SessionManager class>>#initialize)"

	self codeChangeAnnouncer unsubscribe: self.
	self codeChangeAnnouncer weak
		when: ClassRemoved send: #classRemoved: to: self;
		when: ClassRenamed send: #classRenamed: to: self
]

{ #category : #utilities }
GtSessionManager class >> uninstall [
	"Uninstall me and reinstall the normal SessionManager"
	
	| standardSessionManager currentSession|
	standardSessionManager := SessionManager new.
	SessionManager default gtStartupListWithDetails do: [ :each |
		"make sure to use the category of the new manager"
		standardSessionManager 
			register: each third 
			inCategory: (standardSessionManager categoryNamed: each first name) 
			atPriority: each second ]. 
	"change the class of the current session while keeping its identity"
	currentSession := SessionManager default currentSession.
	WorkingSession adoptInstance: currentSession.
	standardSessionManager installSession: currentSession.
	currentSession manager: standardSessionManager.
	SessionManager default: standardSessionManager.
	^ standardSessionManager
]

{ #category : #'session management' }
GtSessionManager >> dumpShutdownEvents [
	self shutDownEventsLog ensureDelete; writeStreamDo: [ :out | 
		self shutDownEvents do: [ :each |
			out
				nextPutAll: each handledId;
				nextPut: $|;
				nextPutAll: each shutDownMethod printString;
				nextPut: $|;
				print: each duration;
				nextPutAll: ' ms';
				nextPutAll: OSPlatform current lineEnding ] ]
]

{ #category : #'gt extensions' }
GtSessionManager >> gtViewSessionFor: aView [
	<gtView>
	^ aView forward
		title: 'Session';
		priority: 40;
		object: [ self currentSession ];
		view: #gtViewDetailsIn:
]

{ #category : #'gt extensions' }
GtSessionManager >> gtViewShutDownEventsFor: aView [
	<gtView>
	self shutDownEvents isEmpty ifTrue: [ ^ aView empty ].
	^ aView columnedList
		title: 'Shutdown events';
		priority: 35;
		items: [ self shutDownEvents ];
		column: #Handler text: #handler;
		column: #Method
			text: [ :each | 
				each shutDownMethod methodClass = Behavior
					ifTrue: [ each shutDownMethod printString asRopedText foreground: Color gray ]
					ifFalse: [ each shutDownMethod ] ];
		column: #Flag
			text: [ :each | each flag ifTrue: [ each flagDescription ] ifFalse: [ 'running' ] ]
			width: 100;
		column: 'Duration (ms)'
			text: [ :each | 
				each duration isZero
					ifTrue: [ 0 asRopedText foreground: Color gray ]
					ifFalse: [ each duration ] ]
			width: 100
]

{ #category : #'gt extensions' }
GtSessionManager >> gtViewStartUpEventsFor: aView [
	<gtView>
	self startUpEvents isEmpty ifTrue: [ ^ aView empty ].
	^ aView columnedList
		title: 'Startup events';
		priority: 30;
		items: [ self startUpEvents ];
		column: #Handler text: #handler;
		column: #Method
			text: [ :each | 
				each startUpMethod methodClass = Behavior
					ifTrue: [ each startUpMethod printString asRopedText foreground: Color gray ]
					ifFalse: [ each startUpMethod ] ];
		column: #Flag
			text: [ :each | each flag ifTrue: [ each flagDescription ] ifFalse: [ 'running' ] ]
			width: 100;
		column: 'Duration (ms)'
			text: [ :each | 
				each duration isZero
					ifTrue: [ 0 asRopedText foreground: Color gray ]
					ifFalse: [ each duration ] ]
			width: 100
]

{ #category : #initialization }
GtSessionManager >> initialize [
	super initialize.
	startUpEvents := OrderedCollection new.
	shutDownEvents := OrderedCollection new
]

{ #category : #'session management' }
GtSessionManager >> newSession [
	| aWorkingSession |
	aWorkingSession := GtWorkingSession new.
	aWorkingSession manager: self.
	^ aWorkingSession
]

{ #category : #accessing }
GtSessionManager >> shutDownEvents [
	^ shutDownEvents
]

{ #category : #'session management' }
GtSessionManager >> shutDownEventsLog [
	^ FileLocator imageDirectory / 'gt-session-manager-shutdown-events.log'
]

{ #category : #accessing }
GtSessionManager >> startUpEvents [
	^ startUpEvents
]
