class ListsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_list, only: [:show, :edit, :update, :destroy, :toggle_visibility]

  def index
    @lists = current_user.lists.includes(:places).order(:name)
  end

  def show
    @places = @list.places.order(:title)
  end

  def edit
  end

  def update
    if @list.update(list_params)
      redirect_to @list, notice: "List updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @list.destroy

    respond_to do |format|
      format.html { redirect_to lists_path, notice: "List deleted." }
      format.turbo_stream { flash.now[:notice] = "List deleted." }
    end
  end

  def toggle_visibility
    @list.toggle_visibility!

    respond_to do |format|
      format.html { redirect_to @list, notice: "Visibility updated." }
      format.turbo_stream
    end
  end

  private

  def set_list
    @list = current_user.lists.find(params[:id])
  end

  def list_params
    params.require(:list).permit(:name, :description, :public, :icon, :color)
  end
end
