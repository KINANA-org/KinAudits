






CREATE PROCEDURE [dbo].[BE_Outlet_Update]
(
	@chainId bigint,
	@outletName nvarchar(255),
	@outletNameEN varchar(255),
	@outletAddress nvarchar(255),
	@outletTypeId bigint,
	@creatorUserId nvarchar(128),
	@outletTelNo nvarchar(255),
	@outletFax nvarchar(255),
	@contactPerson nvarchar(255),
	@contactTelNo nvarchar(255),
	@contactEmail nvarchar(255),
	@distrctId bigint,
	@coord_X float,
	@coord_Y float,
	@grade nvarchar(20),
	@outletImagePath nvarchar(255),
	@isActive bit,
	@remarks nvarchar(255),
	@Original_outletId bigint,
	@outletId bigint
)
AS
	SET NOCOUNT OFF;
			-- Check Arabic Name Duplicates
if   
	( SELECT COUNT(O.outletId) from outlets as O
	WHERE O.outletName = @outletName
	and o.outletId != @outletId
	and o.districtId = @distrctId
	) > 0
	THROW 50000,'THROW Arabic Duplicate Error ',1
	-- Check English Name Duplicates
Else If 
	( SELECT COUNT(O.outletId) from outlets as O
	WHERE O.outletNameEN = @outletNameEN
	and o.outletId != @outletId
	and o.districtId = @distrctId
	) > 0
	THROW 60000,'THROW English Duplicate Error ',1

Else

UPDATE [outlets] SET [chainId] = @chainId, [outletName] = @outletName, [outletNameEN] = @outletNameEN, [outletAddress] = @outletAddress, [outletTypeId] = @outletTypeId, [creatorUserId] = @creatorUserId, [outletTelNo] = @outletTelNo, [outletFax] = @outletFax, [contactPerson] = @contactPerson, [contactTelNo] = @contactTelNo, [contactEmail] = @contactEmail, [districtId] = @distrctId, [coord_LAT] = @coord_X, [coord_Long] = @coord_Y, [grade] = @grade, [outletImagePath] = @outletImagePath, [isActive] = @isActive, [remarks] = @remarks WHERE (([outletId] = @Original_outletId));

GO

