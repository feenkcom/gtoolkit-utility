"
I hold a directory {{gtClass:FileReference}} for use in examples and similar code. I am not polymorphic with {{gtClass:FileReference}}. During managed tests and examples, {{gtClass:GtTemporaryDirectoryTestService}} removes the directory after the run. Outside managed runs, object finalization removes it when I become unreachable.
"
Class {
	#name : #GtTemporaryDirectory,
	#superclass : #Object,
	#instVars : [
		'mutex',
		'reference'
	],
	#category : #'GToolkit-Utility-File'
}

{ #category : #private }
GtTemporaryDirectory class >> registerInCurrentExecutionEnvironment: aTemporaryDirectory [
	GtTemporaryDirectoryTestService
		serviceDo: [ :aService | aService register: aTemporaryDirectory ]
		ifAbsent: [ ^ self ]
]

{ #category : #'private - initialization' }
GtTemporaryDirectory >> ensureCreateTemporaryReference [
	^ mutex
		critical: [ reference
				ifNil: [ reference := FileReference
							newTempFilePrefix: 'gt-temporary-'
							suffix: '-directory'.
					reference ensureCreateDirectory.
					self class finalizationRegistry add: self.
					self class registerInCurrentExecutionEnvironment: self ].
			reference ]
]

{ #category : #finalization }
GtTemporaryDirectory >> finalize [
	reference
		ifNotNil: [ :aDirectory | 
			reference := nil.
			[ aDirectory ensureDeleteAll. ]
				on: Error
				do: [ :anException | 
					"silently ignore errors"
					anException emit ] ].
	super finalize
]

{ #category : #initialization }
GtTemporaryDirectory >> initialize [
	super initialize.
	
	mutex := Mutex new.
	reference := nil.
]

{ #category : #'api - initialization' }
GtTemporaryDirectory >> prefix: aPrefix suffix: aSuffix [
	self
		assert: [ aPrefix isNotNil ]
		description: [ 'Directory prefix must be non-nil' ].
	self
		assert: [ aSuffix isNotNil ]
		description: [ 'Directory suffix must be non-nil' ].
	mutex
		critical: [ self
				assert: [ reference isNil ]
				description: [ 'Directory can be set only once' ].
			reference := FileReference newTempFilePrefix: aPrefix suffix: aSuffix.
			reference ensureCreateDirectory.
			self class finalizationRegistry add: self.
			self class registerInCurrentExecutionEnvironment: self ]
]

{ #category : #printing }
GtTemporaryDirectory >> printOn: aStream [
	super printOn: aStream.

	reference ifNil: [ ^ self ].

	aStream
		nextPut: $(;
		nextPutAll: self reference fullName;
		nextPut: $)
]

{ #category : #'api - accessing' }
GtTemporaryDirectory >> reference [
	<return: #FileReference>
	reference ifNil: [ self ensureCreateTemporaryReference ].
	^ reference
]

{ #category : #'api - initialization' }
GtTemporaryDirectory >> reference: aDirectory [
	self
		assert: [ aDirectory isNotNil ]
		description: [ 'Directory must be non-nil' ].
	self
		assert: [ aDirectory exists and: [ aDirectory isDirectory ] ]
		description: [ 'Directory must be an existing directory' ].
	mutex
		critical: [ self
				assert: [ reference isNil ]
				description: [ 'Directory can be set only once' ].
			reference := aDirectory.
			self class finalizationRegistry add: self.
			self class registerInCurrentExecutionEnvironment: self ]
]
