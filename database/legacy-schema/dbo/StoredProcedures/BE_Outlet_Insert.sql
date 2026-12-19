






CREATE PROCEDURE [dbo].[BE_Outlet_Insert]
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
	@outletoutID bigint OUTPUT
)
AS
	SET NOCOUNT OFF;

	-- Check Arabic Name Duplicates
if   
	( SELECT COUNT(O.outletId) from outlets as O
	WHERE O.outletName = @outletName
	and O.districtId = @distrctId
	) > 0
	THROW 50000,'THROW Arabic Duplicate Error ',1
	-- Check English Name Duplicates
Else If 
	( SELECT COUNT(O.outletId) from outlets as O
	WHERE O.outletNameEN = @outletNameEN
	and O.districtId = @distrctId
	) > 0
	THROW 60000,'THROW English Duplicate Error ',1

Else
INSERT INTO [outlets] ([chainId], [outletName], [outletNameEN], [outletAddress], [outletTypeId], [creatorUserId], [outletTelNo], [outletFax], [contactPerson], [contactTelNo], [contactEmail], [districtId], [coord_Lat], [coord_Long], [grade], [outletImagePath], [isActive], [remarks]) VALUES (@chainId, @outletName, @outletNameEN, @outletAddress, @outletTypeId, @creatorUserId, @outletTelNo, @outletFax, @contactPerson, @contactTelNo, @contactEmail, @distrctId, @coord_X, @coord_Y, @grade, @outletImagePath, @isActive, @remarks);	
select @outletoutID = SCOPE_IDENTITY()

GO

