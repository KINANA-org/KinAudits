






Create PROCEDURE [dbo].[BE_Chain_Update]
(
	@chainName nvarchar(255),
	@chainNameEN varchar(255),
	@isActive bit,
	@remarks nvarchar(255),
	@chainId bigint
)
AS
	SET NOCOUNT OFF;

		-- Check Arabic Name Duplicates
if   
	( SELECT COUNT(c.chainId) from chains as C
	WHERE C.chainName = @chainName 
	and C.chainId != @chainId
	) > 0
	THROW 50000,'THROW Arabic Duplicate Error ',1
	-- Check English Name Duplicates
Else If 
	( SELECT COUNT(c.chainId) from chains as C
	WHERE C.chainNameEN = @chainNameEN
	and C.chainId != @chainId
	) > 0
	THROW 60000,'THROW English Duplicate Error ',1

Else

UPDATE [chains] SET [chainName] = @chainName, [chainNameEN] = @chainNameEN, [isActive] = @isActive, [remarks] = @remarks WHERE (([chainId] = @chainId));
	
SELECT chainId, chainName, chainNameEN, isActive, remarks FROM chains WHERE (chainId = @chainId)

GO

